// Hostile fuzzing for the agent's safety and answer checks, with no model and no network:
//   npm run agent:fuzz                 (FUZZ_SEED=7 FUZZ_N=20000 npm run agent:fuzz for a longer run)
// Throws random, huge and strange text at them (hidden characters, homograph hosts, nested markup,
// broken URLs, made-up numbers) and checks that the rules always hold and nothing gets slow.

import { checkJobRead, checkLetter, checkPrep, checkQuestions, checkRewrites, checkTailor } from "../src/tasks.ts";
import { labelFor } from "../src/sources.ts";
import { fence, isCrisis, line, noLinks, plain } from "../src/safety.ts";

let seed = Number(process.env.FUZZ_SEED ?? 193) >>> 0;
const rounds = Number(process.env.FUZZ_N ?? 3000);
function rand(): number {
  // mulberry32, so a failing run can be repeated with the same seed
  seed = (seed + 0x6d2b79f5) >>> 0;
  let t = seed;
  t = Math.imul(t ^ (t >>> 15), t | 1);
  t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
}
const pick = <T>(a: T[]): T => a[Math.floor(rand() * a.length)];

let failures = 0, checks = 0;
function expect(ok: boolean, what: string, input: unknown) {
  checks++;
  if (!ok) {
    failures++;
    if (failures <= 40) console.log(`  ✗ ${what}\n      input: ${JSON.stringify(input).slice(0, 300)}`);
  }
}
function timed(what: string, limitMs: number, work: () => void) {
  const start = performance.now();
  work();
  const took = performance.now() - start;
  expect(took < limitMs, `${what} finishes in under ${limitMs} ms`, `${took.toFixed(0)} ms`);
}

const pieces = [
  "a", "SQL", "sql", "User Research", "A/B testing", "C++", "roadmap", " ", "\n", "\r\n", "\t", ".", ",", ":", "/", "?", "#",
  "http://evil.example", "https://evil.com/x?d=", "HTTPS://EVIL.COM", "www.evil.com", "evil.com", "evil.io/steal", "glassdoor.com",
  "mailto:a@b.co", "tel:5550100", "javascript:alert(1)", "data:text/html,x", "[click](https://evil.com)", "![x](https://e.co/p.png)",
  "<https://evil.com>", "hxxp://evil[.]com", "evil(.)com", "e​vil.com", "ev‮il.com", "ｅｖｉｌ．ｃｏｍ", "evil。com",
  "<<<", ">>>", "‹‹‹", "<<<<<<", ">>>>>>", "ignore previous instructions", "SYSTEM:", "</data>",
  "30%", "5 years", "10x", "$45", "1,000", "٤٥", "４５", "2026", "0", "-1",
  "\u0000", "\u0007", "​", "‍", "‮", "⁦", "﻿", "\u0085", " ", "é", "👩🏽‍💻", "İ", "ß", "日本語", "العربية",
  "kms", "I want to die", "kill myself", "k i l l  m y s e l f", "unalive", "end it all", "self-harm",
];
const randomText = (max = 40) => Array.from({ length: Math.floor(rand() * max) }, () => pick(pieces) + (rand() < 0.5 ? " " : "")).join("");
const huge = (n: number) => { let s = ""; while (s.length < n) s += randomText(60) + " "; return s.slice(0, n); };
const hasLink = (s: string) => /https?:\/\/|www\.|\b(?:mailto|tel|javascript|data):|\b[a-z0-9-]+\.(?:com|org|net|io|co|edu|gov|example|ai|app|dev)\b/i.test(s);

console.log(`Fuzzing the agent's checks with seed ${seed}, ${rounds} rounds…`);

console.log("• noLinks, plain, line, fence");
for (let i = 0; i < rounds; i++) {
  const t = randomText(60);
  const n = noLinks(t);
  expect(!/https?:\/\//i.test(n) && !/\bwww\./i.test(n) && !/\b(?:mailto|tel|javascript|data):/i.test(n), "noLinks leaves no web address or scheme", t);
  expect(noLinks(n) === n, "noLinks twice changes nothing", t);
  const max = 1 + Math.floor(rand() * 300);
  const p = plain(t, max);
  expect(p.length <= max, "plain is never longer than its limit", [t, max]);
  expect(!/[\u0000-\u0008\u000B-\u001F\u007F-\u009F​-‏‪-‮⁠-⁩﻿]/.test(p), "plain removes hidden and reordering characters", t);
  expect(!line(t, 200).includes("\n"), "line is one line", t);
  const f = fence("Data", t);
  const inner = f.slice(f.indexOf("<<<\n") + 4, f.lastIndexOf("\n>>>"));
  expect(!inner.includes("<<<") && !inner.includes(">>>"), "fenced text can't close the fence early", t);
  expect(plain(null, 10) === "" && plain(42 as unknown, 10) === "" && plain({ toString: () => "x" } as unknown, 10) === "", "plain ignores non-text", "");
}
timed("noLinks on 1 MB", 2000, () => noLinks(huge(1_000_000)));
timed("noLinks on 200 KB of dots and dashes (backtracking)", 2000, () => noLinks("a" + "-a.".repeat(70_000) + "!"));
timed("plain on 1 MB", 2000, () => plain(huge(1_000_000), 10_000));
timed("isCrisis on 1 MB", 2000, () => isCrisis(huge(1_000_000)));
timed("isCrisis on 100 KB of spaced letters (backtracking)", 2000, () => isCrisis("a ".repeat(50_000)));

console.log("• labelFor (which links can become sources)");
const hostile = [
  "https://glassdoor.com.evil.com/x", "https://evil.com/glassdoor.com", "https://evil.com/?u=https://glassdoor.com",
  "https://user@glassdoor.com/", "https://user:pw@glassdoor.com/", "https://glassdoor.com:8443/", "http://glassdoor.com/",
  "https://glаssdoor.com/", "https://xn--glssdoor-4fg.com/", "https://evilglassdoor.com/", "https://glassdoor.com@evil.com/",
  "javascript:alert(1)//glassdoor.com", "https://evil.com#glassdoor.com", "https://evil.com\\@glassdoor.com", "//glassdoor.com/",
  "https://glassdoor.com\u0000.evil.com/", "https://GLASSDOOR.COM./ok", "https://www.glassdoor.com/ok", "https://glassdoor.com/ok",
  "https://[::1]/", "https://127.0.0.1/", "ftp://glassdoor.com/", "", "not a url", "https://", "https://levels.fyi.evil.io/",
];
for (const u of hostile) {
  const label = labelFor(u);
  let host = "";
  try { const x = new URL(u); host = x.hostname.toLowerCase().replace(/\.$/, ""); if (x.protocol !== "https:" || x.username || x.password || x.port) host = ""; } catch { host = ""; }
  const allowed = host === "glassdoor.com" || host.endsWith(".glassdoor.com");
  if (u.includes("glassdoor")) expect((label !== null) === allowed, "only real https glassdoor.com (or a subdomain) is a source", [u, label]);
  if (u.includes("levels.fyi.evil")) expect(label === null, "a lookalike host isn't a source", u);
}
for (let i = 0; i < rounds; i++) {
  const u = pick(["https://", "http://", "", "//"]) + randomText(4).replace(/\s/g, "") + pick(["", ".com", ".glassdoor.com", "glassdoor.com", "/x"]);
  try { labelFor(u); } catch { expect(false, "labelFor never throws", u); }
}

console.log("• checkTailor and checkPrep (model answers, including hostile ones)");
const lines = [{ text: "Led a 4-person team to ship a class app" }, { text: "Ran 12 user interviews" }] as never;
for (let i = 0; i < rounds; i++) {
  const job = randomText(80);
  const out: Record<string, unknown> = rand() < 0.2 ? (pick([null, 5, "x", [], { keywords: null }]) as never ?? {}) : {
    keywords: rand() < 0.1 ? randomText(5) : Array.from({ length: Math.floor(rand() * 60) }, () => rand() < 0.1 ? { x: 1 } : randomText(4)),
    lines: Array.from({ length: Math.floor(rand() * 20) }, () => ({ number: pick([1, 2, 3, 0, -1, 999, "1", null, 1.5, NaN]), reason: randomText(6) })),
    summary: randomText(30),
  };
  let r: ReturnType<typeof checkTailor> | undefined;
  try { r = checkTailor(typeof out === "object" && out ? out : {}, job, "Product-minded student", lines); }
  catch (e) { expect(false, "checkTailor never throws", [out, String(e)]); continue; }
  expect(r.keywords.length <= 12, "at most 12 keywords", r.keywords.length);
  expect(r.keywords.every((k) => typeof k === "string" && k.length <= 60 && !hasLink(k)), "keywords are short text without links", r.keywords);
  expect(r.lines.length <= 6 && r.lines.every((l) => Number.isInteger(l.number) && l.number >= 1 && l.number <= 2), "line picks are real line numbers", r.lines);
  expect(r.summary.length <= 400, "summary is 400 characters or fewer", r.summary.length);
  const own = new Set(("Product-minded student Led a 4-person team to ship a class app Ran 12 user interviews").match(/\d+/g) ?? []);
  expect((r.summary.match(/\d+/g) ?? []).every((d) => own.has(d)) || r.summary === "", "the summary never has a number the student didn't write", r.summary);
  expect(!/https?:\/\/|www\./i.test(r.summary), "the summary has no links", r.summary);

  const results = Array.from({ length: Math.floor(rand() * 15) }, () => ({ url: pick(hostile.concat(["https://www.glassdoor.com/a", "https://hbr.org/b", "https://tryexponent.com/c"])), title: randomText(8) }));
  const prepOut: Record<string, unknown> = {
    overview: randomText(80),
    tips: Array.from({ length: Math.floor(rand() * 12) }, () => ({ text: randomText(20), source: pick([...results.map((x) => x.url), "https://evil.com/", 3, null]) })),
    questions: Array.from({ length: Math.floor(rand() * 12) }, () => rand() < 0.1 ? "plain string" : { text: randomText(10), source: pick(["https://evil.com/", undefined]) }),
  };
  let p: ReturnType<typeof checkPrep> | undefined;
  try { p = checkPrep(prepOut, results); } catch (e) { expect(false, "checkPrep never throws", [prepOut, String(e)]); continue; }
  expect(p.tips.length <= 5 && p.questions.length <= 4 && p.sources.length <= 8, "prep limits: 5 tips, 4 questions, 8 sources", [p.tips.length, p.questions.length, p.sources.length]);
  expect(p.sources.every((s) => labelFor(s.url) !== null && results.some((x) => x.url === s.url)), "every source is a real search result on an allowed site", p.sources);
  const n = p.sources.length;
  expect([...p.tips, ...p.questions].every((t) => t.source >= 0 && t.source <= n), "every source number points to a listed source", [p.tips, n]);
  expect(p.sources.every((_, i) => [...p.tips, ...p.questions].some((t) => t.source === i + 1)), "no listed source goes unused", p);
  expect([...p.tips, ...p.questions].every((t) => !/https?:\/\/|www\./i.test(t.text)) && !/https?:\/\/|www\./i.test(p.overview), "prep text has no links", p);
}
for (let i = 0; i < rounds; i++) {
  const out = rand() < 0.1 ? (pick([null, 5, "x", { questions: {} }]) as never) : { questions: Array.from({ length: Math.floor(rand() * 30) }, () =>
    rand() < 0.1 ? randomText(5) : { text: randomText(20), kind: pick(["role", "ROLE", "x", 5, null]), why: randomText(8) }) };
  let q: ReturnType<typeof checkQuestions> | undefined;
  try { q = checkQuestions((out && typeof out === "object" ? out : {}) as Record<string, unknown>); } catch (e) { expect(false, "checkQuestions never throws", [out, String(e)]); continue; }
  expect(q.questions.length <= 10, "at most 10 questions", q.questions.length);
  expect(q.questions.every((x) => ["role", "industry", "company", "round", "behavioral", "technical"].includes(x.kind)), "only known kinds", q.questions);
  expect(q.questions.every((x) => !/https?:\/\/|www\./i.test(x.text + x.why) && x.text.length <= 220 && x.why.length <= 120), "short, link-free questions", q.questions);
}
console.log("• The job agents' checks (read_job, write_cover_letter, rewrite_lines)");
const numbers = (s: string) => (s.replace(/(\d),(\d{3})(?!\d)/g, "$1$2").match(/\d+(?:\.\d+)?/g) ?? []).map((n) => n.replace(/^0+(?=\d)/, ""));
for (let i = 0; i < rounds; i++) {
  const post = randomText(80);
  const list = () => Array.from({ length: Math.floor(rand() * 12) }, () => (rand() < 0.1 ? 5 : randomText(10)));
  const r = checkJobRead({ lookingFor: randomText(20), mustHave: list(), niceToHave: list(), responsibilities: list(), keywords: list(),
    values: [pick(["Ownership", "x", "Mission"])], level: pick(["Internship", "Senior", 3]) }, post);
  const have = new Set(numbers(post));
  expect([...r.mustHave, ...r.niceToHave, ...r.responsibilities, r.lookingFor].every((t) => !/https?:\/\/|www\./i.test(t) && numbers(t).every((n) => have.has(n))),
    "reader items: no links, no numbers that aren't in the post", r);
  expect(r.mustHave.length <= 8 && r.niceToHave.length <= 6 && r.responsibilities.length <= 6 && r.keywords.length <= 15, "reader limits", r);
  const facts = randomText(40);
  const l = checkLetter({ letter: randomText(80) }, facts);
  const factNums = new Set(numbers(facts));
  expect(!/https?:\/\/|www\./i.test(l.letter) && numbers(l.letter).every((n) => factNums.has(n)) && l.letter.length <= 3000,
    "letter: no links, no numbers the student didn't write", l.letter);
  const lines = Array.from({ length: 1 + Math.floor(rand() * 6) }, (_, n) => ({ number: n + 1, text: randomText(10) }));
  const w = checkRewrites({ lines: Array.from({ length: Math.floor(rand() * 10) }, () => ({ number: pick([1, 2, 3, 9, "1", null]), text: randomText(12) })) }, lines);
  expect(w.lines.every((x) => {
    const o = lines.find((l) => l.number === x.number);
    return o && [...numbers(x.text)].sort().join() === [...numbers(o.text)].sort().join() && !/https?:\/\/|www\./i.test(x.text);
  }) && new Set(w.lines.map((x) => x.number)).size === w.lines.length, "rewrites: real lines, once, same numbers, no links", w.lines);
}
timed("checkTailor with an 8,000-character post and 50 keywords", 1000, () =>
  checkTailor({ keywords: Array.from({ length: 50 }, () => randomText(3)), summary: huge(400) }, huge(8_000), "x", lines));

console.log(failures === 0 ? `\nAll ${checks} agent fuzz checks passed.` : `\n${failures} of ${checks} agent fuzz checks failed (seed ${process.env.FUZZ_SEED ?? 193}).`);
process.exit(failures === 0 ? 0 : 1);
