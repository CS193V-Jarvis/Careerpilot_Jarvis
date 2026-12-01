// Everything the app can ask for (listed in index.ts). Each one checks the request, builds the prompt on the
// server (the app never sends instructions), asks Claude, and checks the answer's shape before
// anything goes back to the phone. Every string in an answer goes through noLinks().

import { complete, completeWithSearch, ModelError, parseObject, type Message, type SearchResult } from "./model.ts";
import { allowedDomains, labelFor } from "./sources.ts";
import * as P from "./prompts.ts";
import { crisisReply, isCrisis, line, noLinks, plain, withoutCrisisTurns, withoutName } from "./safety.ts";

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

const questionKinds = new Set(["role", "industry", "company", "round", "behavioral", "technical"]);

/**
 * Checks a question set: known kinds only (anything else becomes "role"), real questions of 4 to 40
 * words, no links, no repeats, at most 10. The app checks again (QuestionSets.check).
 */
export function checkQuestions(out: Record<string, unknown>) {
  const seen = new Set<string>();
  const questions = arr(out.questions).flatMap((q) => {
    const item = (q ?? {}) as Record<string, unknown>;
    const t = line(noLinks(str(item.text)), 220);
    const words = tokens(t);
    const key = words.join(" ");
    if (words.length < 4 || words.length > 40 || /\[link removed\]/.test(t) || seen.has(key)) return [];
    seen.add(key);
    const kind = str(item.kind).toLowerCase();
    return [{ text: t, kind: questionKinds.has(kind) ? kind : "role", why: line(noLinks(str(item.why)), 120) }];
  }).slice(0, 10);
  return { questions };
}

/** Numbers in a text, with thousands commas ignored and decimals kept ("8,000" = "8000", "3.5" ≠ "35"). */
const numbersIn = (s: string) => (s.replace(/(\d),(\d{3})(?!\d)/g, "$1$2").match(/\d+(?:\.\d+)?/g) ?? []).map((n) => n.replace(/^0+(?=\d)/, ""));
const numbersFrom = (s: string, source: string) => { const have = new Set(numbersIn(source)); return numbersIn(s).every((n) => have.has(n)); };

/**
 * Checks the Job Reader's answer against the post: keywords must be in it (whole words), list items must
 * share a real word with it, numbers must come from it, values and level from fixed lists, no links.
 */
export function checkJobRead(out: Record<string, unknown>, job: string) {
  const postText = ` ${tokens(job).join(" ")} `;
  const postWords = new Set(tokens(job).filter((w) => w.length >= 4));
  const clean = (v: unknown, n: number) => line(noLinks(str(v)), n);
  const ok = (t: string) => t && !/\[link removed\]/.test(t) && numbersFrom(t, job) && tokens(t).some((w) => postWords.has(w));
  const list = (v: unknown, limit: number) => {
    const seen = new Set<string>();
    return arr(v).map((x) => clean(x, 160)).filter((t) => ok(t) && !seen.has(t.toLowerCase()) && seen.add(t.toLowerCase())).slice(0, limit);
  };
  const seenK = new Set<string>();
  const keywords = arr(out.keywords).map((k) => clean(k, 40)).filter((k) => {
    const key = tokens(k).join(" ");
    if (!key || seenK.has(key) || !postText.includes(` ${key} `)) return false;
    seenK.add(key);
    return true;
  }).slice(0, 15);
  const lookingFor = clean(out.lookingFor, 400);
  return {
    lookingFor: lookingFor && !/\[link removed\]/.test(lookingFor) && numbersFrom(lookingFor, job) ? lookingFor : "",
    mustHave: list(out.mustHave, 8), niceToHave: list(out.niceToHave, 6), responsibilities: list(out.responsibilities, 6),
    keywords, values: arr(out.values).map(str).filter((v) => P.valueNames.includes(v)).slice(0, 4),
    level: ["Internship", "New grad", "Early career"].includes(str(out.level)) ? str(out.level) : "",
  };
}

/** The Writer's letter: links removed, and any sentence with a number the student or post didn't have is dropped. */
export function checkLetter(out: Record<string, unknown>, facts: string) {
  const letter = noLinks(str(out.letter)).replace(/\[link removed\]/g, "").slice(0, 4000);
  const kept = (letter.match(/[^.!?\n]+(?:[.!?]+|\n|$)|\n/g) ?? []).filter((s) => numbersFrom(s, facts));
  return { letter: kept.join("").replace(/\n{3,}/g, "\n\n").trim().slice(0, 3000) };
}

/** The Writer's line rewrites: real line numbers, once each, same numbers as the original line, no links. */
export function checkRewrites(out: Record<string, unknown>, lines: { number: number; text: string }[]) {
  const used = new Set<number>();
  const result = arr(out.lines).flatMap((x) => {
    const item = (x ?? {}) as Record<string, unknown>;
    const n = int(item.number);
    const original = lines.find((l) => l.number === n);
    const t = line(noLinks(str(item.text)), 220);
    if (!original || used.has(n) || !t || /\[link removed\]/.test(t)) return [];
    const a = [...numbersIn(t)].sort().join(","), b = [...numbersIn(original.text)].sort().join(",");
    if (a !== b) return [];
    used.add(n);
    return [{ number: n, text: t }];
  });
  return { lines: result.slice(0, 8) };
}

const weakSpots = new Set(["tooShort", "tooLong", "noResult", "noNumbers", "teamNotYou", "offQuestion"]);
const score = (v: unknown) => { const n = int(v); return n >= 1 && n <= 5 ? n : 3; };
const normalized = (s: string) => tokens(s).join(" ");

/** The coach's input: the question, the job, the company reports, the student's facts and the answers so far. */
export function coachInput(body: Record<string, unknown>): P.CoachInput {
  const turns = arr(body.turns).slice(0, 3).map((t) => {
    const x = (t ?? {}) as Record<string, unknown>;
    return { asked: line(x.asked, 300), answer: plain(x.answer, 2500) };
  }).filter((t) => t.asked);
  const question = plain(body.question, max.question);
  if (!question || turns.length === 0 || !turns.some((t) => t.answer)) throw new BadRequest("Send the question and an answer.");
  const stories: P.Story[] = arr(body.stories).slice(0, 8).map((s) => {
    const st = (s ?? {}) as Record<string, unknown>;
    return { title: line(st.title, 80), situation: line(st.situation, 200), action: line(st.action, 200), result: line(st.result, 200) };
  }).filter((s) => s.title);
  return {
    question, category: line(body.category, 40), tip: line(body.tip, 200), company: line(body.company, 60),
    role: line(body.role, 80), job: plain(body.job, 2500), prep: companyPrep(body.prep),
    focus: strings(body.focus, 4, 60), stories, lines: strings(body.lines, 20, 200), turns,
  };
}

/**
 * The coach's turn: a short spoken reaction (no links), and a follow-up only if one is left, it's a real
 * question (ends with "?", 4 to 40 words) and it wasn't already asked. Scores 1 to 5; weak spots from the app's list.
 */
export function checkCoachTurn(out: Record<string, unknown>, asked: string[], followUpsLeft: number) {
  const reaction = line(noLinks(str(out.reaction)), 300).replace(/\[link removed\]/g, "").trim();
  let followUp = line(noLinks(str(out.followUp)), 240).trim();
  const words = tokens(followUp).length;
  const askedBefore = new Set(asked.map(normalized));
  if (followUpsLeft <= 0 || !followUp.endsWith("?") || words < 4 || words > 40 || /\[link removed\]/.test(followUp)
      || askedBefore.has(normalized(followUp))) followUp = "";
  return {
    reaction, followUp, structure: score(out.structure), specifics: score(out.specifics),
    weakSpots: [...new Set(arr(out.weakSpots).map(str).filter((w) => weakSpots.has(w)))],
  };
}

/** The coach's review: the stronger answer can't invent numbers (they become "[your number]"); no links anywhere. */
export function checkCoachReview(out: Record<string, unknown>, r: P.CoachInput) {
  const source = [r.question, ...r.turns.flatMap((t) => [t.asked, t.answer]), ...r.lines,
    ...r.stories.flatMap((s) => [s.title, s.situation, s.action, s.result])].join(" ");
  const clean = (v: unknown, n: number) => line(noLinks(str(v)), n).replace(/\[link removed\]/g, "").trim();
  const stronger = placeholderNumbers(noLinks(str(out.stronger)).replace(/\[link removed\]/g, "").trim().slice(0, 1400), source);
  return {
    strengths: arr(out.strengths).map((x) => clean(x, 160)).filter(Boolean).slice(0, 2),
    topFix: clean(out.topFix, 240), stronger,
    structure: score(out.structure), specifics: score(out.specifics),
  };
}

/** Every task `run` knows, so the endpoint can turn others away before counting them (#220). */
export const taskNames: ReadonlySet<string> = new Set([
  "assistant", "top_picks", "brief", "daily_focus", "suggest_tasks", "tailor", "prep", "interview",
  "interview_draft", "read_job", "write_cover_letter", "rewrite_lines", "coach_turn", "coach_review",
  "interview_questions",
]);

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
      // A crisis message gets the fixed reply and never reaches the model (same as the app), and an
      // earlier one isn't sent with a later question either (issue #256).
      if (isCrisis(last.content)) return { text: crisisReply, crisis: true };
      const answer = await complete([{ role: "system", content: P.assistantInstructions(context) }, ...withoutCrisisTurns(history)]);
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
      // Resume headers up to 100 characters and lines up to 240, like the app (ResumeParser, #194).
      const lines = arr(body.lines).slice(0, max.lines).map((l) => {
        const item = (l ?? {}) as Record<string, unknown>;
        return { section: line(item.section, 100), text: line(item.text, 240) };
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
      if (history.some((m) => m.role === "user" && isCrisis(m.content))) return { text: crisisReply, crisis: true };
      const last = history.at(-1);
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

    case "read_job": {
      // The Job Reader: only the post, company and role. Nothing about the student.
      const company = line(body.company, 60), role = line(body.role, 80), job = plain(body.job, 4000);
      if (job.length < 100) throw new BadRequest("Send the job post.");
      return checkJobRead(parseObject(await ask(P.readerInstructions, P.readJobPrompt(company, role, job))), job);
    }

    case "write_cover_letter": {
      // The Writer: the student's own resume facts (cloud AI is on, so they agreed), never their name.
      const r: P.WriterInput = {
        company: line(body.company, 60), role: line(body.role, 80), job: plain(body.job, 4000),
        lookingFor: line(body.lookingFor, 400), mustHave: strings(body.mustHave, 8, 160), keywords: strings(body.keywords, 15, 40),
        summary: withoutName(plain(body.summary, 400)), education: line(body.education, 200), skills: strings(body.skills, 20, 40),
        chatNotes: strings(body.chatNotes, 6, 220),
        lines: arr(body.lines).slice(0, 8).map((l) => {
          const item = (l ?? {}) as Record<string, unknown>;
          return { section: line(item.section, 100), text: line(item.text, 240) };
        }).filter((l) => l.text),
      };
      if (!r.role || !r.company) throw new BadRequest("Send the company and role.");
      const facts = [r.summary, r.education, r.skills.join(" "), ...r.lines.map((l) => l.text), ...r.chatNotes, r.job].join("\n");
      return checkLetter(parseObject(await ask(P.writerInstructions, P.coverLetterPrompt(r))), facts);
    }

    case "rewrite_lines": {
      const lines = arr(body.lines).slice(0, 8).map((l) => {
        const item = (l ?? {}) as Record<string, unknown>;
        return { number: int(item.number), text: line(item.text, 240) };
      }).filter((l) => Number.isInteger(l.number) && l.number >= 1 && l.number <= 8 && l.text);
      if (lines.length === 0) throw new BadRequest("Send at least one resume line.");
      const r = { company: line(body.company, 60), role: line(body.role, 80), keywords: strings(body.keywords, 15, 40),
        mustHave: strings(body.mustHave, 8, 160), skills: strings(body.skills, 20, 40), lines };
      return checkRewrites(parseObject(await ask(P.writerInstructions, P.rewriteLinesPrompt(r))), lines);
    }

    case "coach_turn": {
      // The coach's reaction and follow-up. The student's answers go in only for this question.
      const r = coachInput(body);
      const followUpsLeft = Math.max(0, Math.min(2, int(body.followUpsLeft) || 0));
      if (r.turns.some((t) => isCrisis(t.answer))) return { reaction: crisisReply, followUp: "", structure: 3, specifics: 3, weakSpots: [], crisis: true };
      const out = parseObject(await ask(P.coachTurnInstructions, P.coachTurnPrompt(r, followUpsLeft)));
      if (!str(out.reaction)) throw new ModelError("The AI left out the reaction.");
      return checkCoachTurn(out, r.turns.map((t) => t.asked), followUpsLeft);
    }

    case "coach_review": {
      // The end of a coached question: strengths, the one fix, and a stronger answer from their own facts.
      const r = coachInput(body);
      if (r.turns.some((t) => isCrisis(t.answer))) return { strengths: [], topFix: "", stronger: crisisReply, structure: 3, specifics: 3, crisis: true };
      const out = parseObject(await ask(P.coachTurnInstructions, P.coachReviewPrompt(r)));
      if (!str(out.topFix) && !str(out.stronger)) throw new ModelError("The AI left out the review.");
      return checkCoachReview(out, r);
    }

    case "interview_questions": {
      // Only the job's own details: nothing about the student. The post is someone else's text (fenced).
      const r = { company: line(body.company, 60), role: line(body.role, 80), round: line(body.round, 40),
        format: line(body.format, 20), industry: line(body.industry, 40), job: plain(body.job, 3000) };
      if (!r.role && !r.company) throw new BadRequest("Send the role or the company.");
      return checkQuestions(parseObject(await ask(P.coachInstructions, P.interviewQuestionsPrompt(r))));
    }

    default:
      throw new BadRequest("Unknown task.");
  }
}
