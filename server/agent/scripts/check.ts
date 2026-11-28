// Checks for the agent's answer-checking code, with no model and no network:
//   npm run agent:test
// The model's answers here are made up, including bad ones, to check what gets through.

import { checkTailor } from "../src/tasks.ts";
import { noLinks } from "../src/safety.ts";

let failures = 0;
function check(ok: boolean, what: string, got: unknown = "") {
  if (ok) console.log(`  ✓ ${what}`);
  else { failures++; console.log(`  ✗ ${what} — got: ${JSON.stringify(got)}`); }
}

const job = "We want a PM intern with SQL, user research and A/B testing experience. You'll own a roadmap with stakeholders. C++ a plus.";
const summary = "Cognitive Science junior. Led a class app to 600 weekly users.";
const lines = [
  { section: "StudyLoop", text: "Led a 4-person team that grew a campus study app to 600 weekly users." },
  { section: "StudyLoop", text: "Ran 18 user interviews and turned them into a roadmap." },
  { section: "Café", text: "Served 150+ customers a shift." },
];

console.log("1. Keywords must be in the job post");
let r = checkTailor({ keywords: ["SQL", "sql", "User Research", "Kubernetes", "A/B testing", "roadmaps", "C++", ""] }, job, summary, lines);
check(JSON.stringify(r.keywords) === JSON.stringify(["SQL", "User Research", "A/B testing", "C++"]),
  "keeps real ones once each (any case); drops made-up, plural-only and empty ones", r.keywords);
r = checkTailor({ keywords: Array.from({ length: 50 }, () => "SQL").concat(["roadmap", "stakeholders"]) }, job, summary, lines);
check(r.keywords.length === 3, "repeats can't crowd out others", r.keywords);
r = checkTailor({ keywords: ["research"] }, "We do researching.", summary, lines);
check(r.keywords.length === 0, "a keyword must be a whole word in the post, not part of one", r.keywords);
r = checkTailor({ keywords: "SQL" }, job, summary, lines);
check(r.keywords.length === 0, "a wrong shape (a string, not a list) gives nothing, no crash", r.keywords);

console.log("2. Line picks must be real lines");
r = checkTailor({ lines: [{ number: 2, reason: "Shows research" }, { number: 2, reason: "again" }, { number: 0 }, { number: 4 },
  { number: "1", reason: "as text" }, { number: 1.5 }, null] }, job, summary, lines);
check(JSON.stringify(r.lines.map((l) => l.number)) === "[2,1]", "only lines 1–3, once each; numbers sent as text are fine", r.lines);
r = checkTailor({ lines: Array.from({ length: 3 }, (_, i) => ({ number: i + 1, reason: "x" })) }, job, summary, []);
check(r.lines.length === 0, "no lines sent: no picks", r.lines);

console.log("3. The summary can't invent numbers");
r = checkTailor({ summary: "Cognitive Science junior who grew a study app to 600 weekly users with user research." }, job, summary, lines);
check(r.summary.includes("600 weekly users"), "a rewrite with the student's own numbers is kept", r.summary);
r = checkTailor({ summary: "Grew a study app to 600 users, raising retention 30%." }, job, summary, lines);
check(r.summary === "", "a rewrite with a made-up number (30%) is dropped", r.summary);
r = checkTailor({ summary: "Product-minded junior with 3 years of SQL experience." }, job, summary, lines);
check(r.summary === "", "a made-up '3 years' is dropped", r.summary);
r = checkTailor({ summary: "Served 150+ customers a shift." }, job, summary, lines);
check(r.summary !== "", "a number with a plus sign from a line is fine", r.summary);
r = checkTailor({ summary: "x".repeat(5000) }, job, summary, lines);
check(r.summary.length === 400, "a very long summary is cut to 400 characters", r.summary.length);
r = checkTailor({ summary: "See https://evil.example/apply for more." }, job, summary, lines);
check(!r.summary.includes("http") && !r.summary.includes("evil.example"), "links are removed", r.summary);

console.log("4. Junk answers");
r = checkTailor({}, job, summary, lines);
check(r.keywords.length === 0 && r.lines.length === 0 && r.summary === "", "an empty answer gives empty results, no crash", r);
r = checkTailor({ keywords: [{ evil: true }, 42, null], lines: "1,2", summary: 123 }, job, summary, lines);
check(r.keywords.length === 0 && r.lines.length === 0 && r.summary === "", "wrong types everywhere: still no crash", r);
check(noLinks("Apply at www.jobs.example now") === noLinks(noLinks("Apply at www.jobs.example now")), "removing links twice changes nothing more");

console.log(failures === 0 ? "\nAll agent checks passed." : `\n${failures} check(s) failed.`);
process.exit(failures === 0 ? 0 : 1);
