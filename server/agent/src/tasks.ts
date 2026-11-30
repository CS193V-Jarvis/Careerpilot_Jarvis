// The nine things the app can ask for. Each one checks the request, builds the prompt on the
// server (the app never sends instructions), asks Claude, and checks the answer's shape before
// anything goes back to the phone. Every string in an answer goes through noLinks().

import { complete, completeWithSearch, ModelError, parseObject, type Message, type SearchResult } from "./model.ts";
import { allowedDomains, labelFor } from "./sources.ts";
import * as P from "./prompts.ts";
import { crisisReply, isCrisis, line, noLinks, plain, withoutName } from "./safety.ts";

export class BadRequest extends Error {}

const ignore = new Set(["with", "from", "days", "reply", "saved", "sent", "intern", "about", "your",
  "that", "this", "today", "write", "prepare", "follow", "practice"]);
const keys = (s: string) => new Set(s.toLowerCase().split(/[^\p{L}\p{N}]+/u).filter((w) => w.length > 3 && !ignore.has(w)));
function focusTitle(title: string, candidate: string): string {
  const t = title.trim(), k = keys(candidate);
  return t && [...keys(t)].some((w) => k.has(w)) ? t : candidate;
}

// Limits. The app's own data is far smaller; these stop abuse and long-prompt tricks.
const max = { context: 6000, question: 1000, history: 12, item: 300, details: 1500, list: 15, interests: 20,
  job: 8000, summary: 400, lines: 40 };

const str = (v: unknown) => (typeof v === "string" ? v : "");
const arr = (v: unknown) => (Array.isArray(v) ? v : []);
const strings = (v: unknown, limit: number, each = max.item) =>
  arr(v).slice(0, limit).map((x) => line(x, each)).filter(Boolean);
const text = (v: unknown) => noLinks(str(v).trim());
const int = (v: unknown) => (typeof v === "number" && Number.isInteger(v) ? v : typeof v === "string" ? parseInt(v, 10) : NaN);

function ask(instructions: string, prompt: string) {
  return complete([{ role: "system", content: instructions }, { role: "user", content: prompt }]);
}

/** Keeps picks whose number is on the list, once each, like the app does. */
function validPicks(raw: unknown, count: number, limit: number) {
  const used = new Set<number>();
  return arr(raw).flatMap((p) => {
    const pick = (p ?? {}) as Record<string, unknown>;
    const n = int(pick.number);
    if (!(n >= 1 && n <= count) || used.has(n)) return [];
    used.add(n);
    return [{ number: n, title: text(pick.title), reason: text(pick.reason) }];
  }).slice(0, limit);
}

/** Lowercase words and numbers, for comparing texts. */
const tokens = (s: string) => s.toLowerCase().split(/[^\p{L}\p{N}+#]+/u).filter(Boolean);

/**
 * Checks the model's tailoring answer against what the student and the post actually say:
 * - keywords must appear in the job post (whole words), once each, at most 12;
 * - line picks must be real line numbers, once each, at most 6;
 * - the summary is dropped if it has a number that isn't in the student's own summary or lines
 *   (a made-up "30%" or "5 years" is the most common way a rewrite invents facts).
 */
export function checkTailor(out: Record<string, unknown>, job: string, summary: string, lines: P.ResumeLine[]) {
  const jobText = ` ${tokens(job).join(" ")} `;
  const seen = new Set<string>();
  const keywords = arr(out.keywords).map((k) => line(k, 60)).filter((k) => {
    const key = tokens(k).join(" ");
    if (!key || seen.has(key) || !jobText.includes(` ${key} `)) return false;
    seen.add(key);
    return true;
  }).slice(0, 12).map(noLinks);
  const picks = validPicks(out.lines, lines.length, 6).map(({ number, reason }) => ({ number, reason }));
  const own = new Set(tokens([summary, ...lines.map((l) => l.text)].join(" ")).filter((t) => /\d/.test(t)));
  let rewrite = text(out.summary).slice(0, 400);
  if (tokens(rewrite).some((t) => /\d/.test(t) && !own.has(t))) rewrite = "";
  return { keywords, lines: picks, summary: rewrite };
}

/**
 * Checks interview prep against the search results it came from. Links are never taken from the
 * model's text: each tip names a result URL, and only results that came back from the search, on an
 * allowed site (sources.ts), become numbered sources. A tip or question with an unknown source is
 * kept without one (it's labeled "General advice" in the app).
 */
export function checkPrep(out: Record<string, unknown>, results: SearchResult[]) {
  const sources: { title: string; url: string; label: string }[] = [];
  const known = new Map<string, number>();
  const key = (u: string) => u.replace(/#.*$/, "").replace(/\/$/, "");
  for (const r of results) {
    const label = labelFor(r.url);
    if (!label || known.has(key(r.url)) || sources.length >= 8) continue;
    known.set(key(r.url), sources.length + 1);
    sources.push({ title: line(r.title, 120) || "Source", url: r.url, label });
  }
  const used = new Set<number>();
  const items = (raw: unknown, limit: number) => {
    const kept = arr(raw).flatMap((x) => {
      const item = (x ?? {}) as Record<string, unknown>;
      const t = text(item.text).slice(0, 300);
      if (!t) return [];
      const n = typeof item.source === "string" ? known.get(key(item.source)) : undefined;
      return [{ text: t, source: n ?? 0 }];
    }).slice(0, limit);
    // Only items that are kept count their source as used.
    for (const i of kept) if (i.source) used.add(i.source);
    return kept;
  };
  const tips = items(out.tips, 5);
  const questions = items(out.questions, 4);
  // Keep only the sources something points to, renumbered from 1.
  const order = [...used].sort((a, b) => a - b);
  const renumber = new Map(order.map((n, i) => [n, i + 1]));
  const fix = (list: { text: string; source: number }[]) => list.map((i) => ({ ...i, source: renumber.get(i.source) ?? 0 }));
  return { overview: text(out.overview).slice(0, 400), tips: fix(tips), questions: fix(questions),
    sources: order.map((n) => sources[n - 1]) };
}

const personas = new Set(["recruiter", "manager", "case", "technical"]);

/** Company findings the app got from the prep task. Web text: cleaned, kept short, and fenced in the prompt. */
export function companyPrep(v: unknown): P.CompanyPrep | null {
  if (!v || typeof v !== "object") return null;
  const p = v as Record<string, unknown>;
  const out = { overview: line(p.overview, 400), tips: strings(p.tips, 5, 200), questions: strings(p.questions, 6, 200) };
  return out.overview || out.tips.length || out.questions.length ? out : null;
}

/**
 * Checks a drafted interview answer against the student's own words:
 * - a number they didn't write becomes a placeholder, "[your number]", so nothing is made up;
 * - the story must be one of theirs (exact title) or empty;
 * - at most 3 short tips; every string loses its links.
 */
/** A number the student never wrote becomes "[your number]", so AI text can't invent results. */
export function placeholderNumbers(answer: string, source: string): string {
  const known = new Set(source.match(/\d+(?:[.,]\d+)?/g) ?? []);
  return answer.replace(/\$?\d+(?:[.,]\d+)?(?:\s?%|\s?percent|k\b|x\b)?/gi, (m) => {
    const digits = m.match(/\d+(?:[.,]\d+)?/)?.[0] ?? "";
    return known.has(digits) ? m : "[your number]";
  });
}

export function checkDraft(out: Record<string, unknown>, stories: P.Story[], lines: string[], attempt: string, question: string) {
  const source = [question, attempt, ...lines, ...stories.flatMap((s) => [s.title, s.situation, s.action, s.result])].join(" ");
  const answer = placeholderNumbers(text(out.answer).slice(0, 1500), source);
  const titles = new Set(stories.map((s) => s.title));
  const story = titles.has(str(out.story).trim()) ? str(out.story).trim() : "";
  const tips = arr(out.tips).map(text).map((t) => t.slice(0, 160)).filter(Boolean).slice(0, 3);
  return { answer, story, tips };
}

export async function run(task: string, body: Record<string, unknown>): Promise<unknown> {
  switch (task) {
    case "assistant": {
      const context = withoutName(plain(body.context, max.context));
      const history: Message[] = arr(body.messages).slice(-max.history).flatMap((m) => {
        const msg = (m ?? {}) as Record<string, unknown>;
        const role = msg.role === "assistant" ? "assistant" : msg.role === "user" ? "user" : null;
        const content = plain(msg.content, max.question);
        return role && content ? [{ role, content }] : [];
      });
      const last = history.at(-1);
      if (!last || last.role !== "user") throw new BadRequest("Send messages ending with the student's question.");
      // A crisis message gets the fixed reply and never reaches the model (same as the app).
      if (isCrisis(last.content)) return { text: crisisReply, crisis: true };
      const answer = await complete([{ role: "system", content: P.assistantInstructions(context) }, ...history]);
      return { text: noLinks(answer) };
    }

    case "top_picks": {
      const interests = strings(body.interests, max.interests, 60);
      const events = arr(body.events).slice(0, max.list).map((e) => {
        const ev = (e ?? {}) as Record<string, unknown>;
        return { title: line(ev.title, 200), whenText: line(ev.whenText, 60), about: line(ev.about, 100) };
      });
      if (events.length === 0) throw new BadRequest("Send at least one event.");
      const out = parseObject(await ask(P.eventInstructions, P.topPicksPrompt(interests, events)));
      return { headline: text(out.headline), picks: validPicks(out.picks, events.length, 3).map(({ number, reason }) => ({ number, reason })) };
    }

    case "brief": {
      const e = (body.event ?? {}) as Record<string, unknown>;
      const event = {
        title: line(e.title, 200), whenText: line(e.whenText, 60), place: line(e.place, 160),
        format: line(e.format, 40), types: strings(e.types, 6, 60), details: plain(e.details, max.details),
      };
      if (!event.title) throw new BadRequest("Send an event.");
      const out = parseObject(await ask(P.eventInstructions, P.briefPrompt(strings(body.interests, max.interests, 60), event)));
      const takeaways = arr(out.takeaways).map(text).filter(Boolean).slice(0, 3);
      if (!str(out.summary)) throw new ModelError("The AI left out the summary.");
      return { summary: text(out.summary), whyForYou: text(out.whyForYou), takeaways, questionToAsk: text(out.questionToAsk) };
    }

    case "daily_focus": {
      const candidates = strings(body.candidates, 12);
      if (candidates.length === 0) return { summary: "", picks: [] };
      const context = withoutName(plain(body.context, max.context));
      const out = parseObject(await ask(P.coachInstructions, P.dailyFocusPrompt(context, candidates)));
      // A title must be about its item, or the item's own text is used (AIPrompts.focusTitle in the app).
      const picks = validPicks(out.picks, candidates.length, 3)
        .map((p) => ({ ...p, title: focusTitle(p.title, candidates[p.number - 1]) }));
      return { summary: text(out.summary), picks };
    }

    case "suggest_tasks": {
      const context = withoutName(plain(body.context, max.context));
      const out = parseObject(await ask(P.coachInstructions, P.suggestTasksPrompt(context, strings(body.existing, 10))));
      return { tasks: arr(out.tasks).map(text).map((t) => t.slice(0, 120)).filter(Boolean).slice(0, 3) };
    }

    case "tailor": {
      const job = plain(body.job, max.job);
      const summary = plain(body.summary, max.summary);
      const lines = arr(body.lines).slice(0, max.lines).map((l) => {
        const item = (l ?? {}) as Record<string, unknown>;
        return { section: line(item.section, 60), text: line(item.text, 200) };
      }).filter((l) => l.text);
      if (job.length < 50) throw new BadRequest("Send the job post.");
      if (lines.length === 0) throw new BadRequest("Send at least one resume line.");
      const out = parseObject(await ask(P.coachInstructions, P.tailorPrompt(job, summary, lines)));
      return checkTailor(out, job, summary, lines);
    }

    case "prep": {
      // Only the company, role and round name are sent: nothing about the student, so a search
      // query can't carry their data anywhere.
      const company = line(body.company, 60), role = line(body.role, 80), round = line(body.round, 40) || "Interview";
      if (!company || !role) throw new BadRequest("Send the company and role.");
      const { text: answer, results } = await completeWithSearch(P.coachInstructions, P.prepPrompt(company, role, round), allowedDomains, 3);
      return checkPrep(parseObject(answer), results);
    }

    case "interview": {
      // The interviewer's next turn. Only the role, company, job post and this conversation go in.
      const persona = (personas.has(str(body.persona)) ? str(body.persona) : "manager") as P.Persona;
      const role = line(body.role, 80), company = line(body.company, 60), job = plain(body.job, 3000);
      const history: Message[] = arr(body.messages).slice(-16).flatMap((m) => {
        const msg = (m ?? {}) as Record<string, unknown>;
        const r = msg.role === "assistant" ? "assistant" : msg.role === "user" ? "user" : null;
        const content = plain(msg.content, max.question * 2);
        return r && content ? [{ role: r, content }] : [];
      });
      const last = history.at(-1);
      if (last?.role === "user" && isCrisis(last.content)) return { text: crisisReply, crisis: true };
      // Starting: the model needs a user turn to answer.
      if (!last || last.role === "assistant") history.push({ role: "user", content: last ? "(The student is ready for the next question.)" : "(The student is ready. Greet them in one sentence and ask your first question.)" });
      const reply = await complete([{ role: "system", content: P.interviewerInstructions(persona, role, company, job, companyPrep(body.prep)) }, ...history]);
      return { text: noLinks(reply).slice(0, 800) };
    }

    case "interview_draft": {
      // An answer the student could give, built only from their own stories and resume lines.
      const persona = (personas.has(str(body.persona)) ? str(body.persona) : "manager") as P.Persona;
      const question = plain(body.question, max.question), attempt = plain(body.attempt, 2000);
      if (!question) throw new BadRequest("Send the question.");
      if (isCrisis(attempt)) return { answer: crisisReply, story: "", tips: [], crisis: true };
      const stories: P.Story[] = arr(body.stories).slice(0, 12).map((s) => {
        const st = (s ?? {}) as Record<string, unknown>;
        return { title: line(st.title, 80), situation: line(st.situation, 200), action: line(st.action, 200), result: line(st.result, 200) };
      }).filter((s) => s.title);
      const lines = strings(body.lines, max.lines, 200);
      const out = parseObject(await ask(P.coachInstructions, P.draftPrompt(persona, question, line(body.role, 80),
        line(body.company, 60), stories, lines, attempt, companyPrep(body.prep))));
      if (!str(out.answer)) throw new ModelError("The AI left out the answer.");
      return checkDraft(out, stories, lines, attempt, question);
    }

    case "cover_letter": {
      // A cover letter from the job post and the student's own resume lines and stories. No name is
      // sent: the letter ends with "[Your name]", which the app fills in on the phone.
      const job = plain(body.job, max.job);
      if (job.length < 50) throw new BadRequest("Send the job post.");
      const stories: P.Story[] = arr(body.stories).slice(0, 8).map((s) => {
        const st = (s ?? {}) as Record<string, unknown>;
        return { title: line(st.title, 80), situation: line(st.situation, 200), action: line(st.action, 200), result: line(st.result, 200) };
      }).filter((s) => s.title);
      const lines = strings(body.lines, 12, 200), summary = plain(body.summary, max.summary);
      const out = parseObject(await ask(P.coachInstructions, P.coverLetterPrompt(line(body.company, 60), line(body.role, 80),
        job, summary, lines, stories)));
      if (!str(out.letter)) throw new ModelError("The AI left out the letter.");
      // Numbers must be the student's own (or the post's, like a team size it mentions).
      const source = [summary, job, ...lines, ...stories.flatMap((s) => [s.situation, s.action, s.result])].join(" ");
      return { letter: placeholderNumbers(text(out.letter).slice(0, 4000), source) };
    }

    default:
      throw new BadRequest("Unknown task.");
  }
}
