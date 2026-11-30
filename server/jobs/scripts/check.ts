// Checks the rules that decide which postings are student roles and read apply-by dates.
// No network: npm run jobs:test
import { applyByFrom, areasFor, isStudentRole, kindFor, plainText } from "../src/match.ts";

let pass = 0, fail = 0;
const ok = (c: boolean, what: string, got: unknown = "") => {
  if (c) { pass++; console.log("  ✓", what); } else { fail++; console.log("  ✗", what, "— got:", got); }
};

console.log("Student roles, including MBA and early-career programs");
for (const t of ["Software Engineer Intern", "2027 MBA Intern – Product Manager", "Senior Brand Manager MBA Internship (2028 Graduates – MBA)",
  "Senior Brand Manager (2027 MBA Graduates)", "Associate Product Manager", "Post-MBA Associate, Strategy", "Brex Rotational Program",
  "Associate, Dasher & Logistics — Rotational Leadership Program", "Leadership Development Program - Finance", "Associate Brand Manager",
  "Capital Markets Specialist I (2027 Early Career Program)", "Summer Associate", "Management Trainee",
  "PhD Intern, AI Applied Scientist (2027)", "Research Scientist, PhD", "AI Research Engineer, New PhD Graduate",
  "Postdoctoral Researcher, Climate", "AI Residency Program", "Data Scientist (Master's)", "Machine Learning Engineer, Ph.D. 2027"]) {
  ok(isStudentRole(t), `kept: ${t}`);
}
for (const t of ["Senior Software Engineer", "Staff Product Manager", "University Recruiter", "Senior Recruiter, MBA Programs",
  "Director, Product Management", "Lead Data Scientist", "Senior Associate Brand Manager", "Account Executive",
  "Senior Research Scientist, PhD", "Staff Engineer (PhD preferred)"]) {
  ok(!isStudentRole(t), `left out: ${t}`);
}
ok(kindFor("2027 MBA Intern – Product Manager") === "internship", "MBA intern is an internship");
ok(areasFor("Brex Rotational Program", "finance").join() === "finance", "a general title gets the company's main area");
ok(areasFor("Product Manager MBA Intern", "finance").includes("product"), "a title with an area keeps its own");
ok(areasFor("Summer Intern", undefined).length === 0, "on a list of many companies there's no main area to fall back on");
ok(kindFor("Senior Brand Manager (2027 MBA Graduates)") === "newgrad", "post-MBA role counts as new grad");
ok(kindFor("Brex Rotational Program") === "newgrad", "rotational program counts as new grad");
ok(kindFor("Research Scientist, PhD") === "newgrad", "a PhD role counts as new grad (for people finishing a PhD)");
ok(kindFor("PhD Intern, AI Applied Scientist") === "internship", "a PhD intern is an internship");
ok(kindFor("Postdoctoral Researcher, Climate") === "other", "a postdoc is under Fellowships & more");

console.log("Apply-by dates");
const posted = new Date(Date.UTC(2026, 10, 1)); // Nov 1, 2026
const iso = (d: Date | null) => d?.toISOString().slice(0, 10) ?? null;
const cases: [string, string | null][] = [
  ["Please apply by March 1, 2027 to be considered.", "2027-03-01"],
  ["Application deadline: 1/15/2027", "2027-01-15"],
  ["Applications close on 15th January 2027.", "2027-01-15"],
  ["Applications are due Dec. 5", "2026-12-05"],
  ["Apply by Feb 3 for priority review", "2027-02-03"],
  ["Deadline to apply: 2027-02-28", "2027-02-28"],
  ["Accepting applications until October 10", "2027-10-10"],
  ["This internship starts June 2027. Rolling review.", null],
  ["Apply by March 1, 2029", null],
  ["No dates here at all", null],
];
for (const [text, want] of cases) ok(iso(applyByFrom(text, posted)) === want, `"${text}" → ${want}`, iso(applyByFrom(text, posted)));
ok(plainText("&lt;p&gt;Apply by &lt;strong&gt;March 1&lt;/strong&gt;&lt;/p&gt;").trim() === "Apply by March 1", "HTML is turned into plain text");

console.log(`\n${pass} passed, ${fail} failed`);
process.exit(fail ? 1 : 0);
