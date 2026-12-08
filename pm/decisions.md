# Decisions
| ID | Date | Decision | Status | Decided by | Revisit |
|---|---|---|---|---|---|
| D-001 | 2026-12-07 | Primary user is early-career job seekers, not only Stanford students | decided | Esther | after first pilot interviews, or 2027-01-15 |
| D-002 | 2026-12-07 | Goal for the next few weeks is real job seekers using the app, not only the class demo | decided | Esther | 2027-01-15 |
| D-003 | 2026-12-07 | AI helpers below their eval bar may ship in the pilot only under a limited, logged waiver | decided | Esther | each waiver's re-test date |
| D-004 | 2026-12-07 | When Claude fails and Apple is off, show the built-in/template version plus a one-line note | decided | Esther | pilot week 2 |
| D-005 | 2026-12-07 | Pilot users must be 18+ (recruitment rule + age question at sign-up) | decided | Esther | when legal answers privacy-review Q2 |
| D-006 | 2026-12-07 | "Make it stronger" moves from ai-job-helpers to the Resume feature | decided | Esther | — |

---
## D-001 — Primary user is early-career job seekers
- **Date:** 2026-12-07 · **Status:** decided
- **Decided by:** Esther · **Consulted:** PM lead (setup)
- **Context:** README and Discover are Stanford-focused; the team has only tested with itself. The team needed one primary segment for specs and metrics.
- **Options considered:**
  | Option | For | Against |
  |---|---|---|
  | Stanford students | Matches Discover's Stanford events; easy to recruit | Small market; Discover value doesn't travel |
  | Any college student | Larger; same needs | Discover still Stanford-only |
  | Early-career job seekers | Largest; jobs/interview features apply to all | Discover and some copy are student-specific |
- **Decision:** Build for early-career job seekers (students, recent grads, early switchers).
- **Why:** Esther's call in setup. Jobs and interview helpers work for anyone early in their career.
- **What it changes:** pm/context.md Users; R-001 (Discover is Stanford-only); pilot recruiting.
- **Revisit:** after first pilot interviews, or 2027-01-15.
- **Sources:** setup questions, 2026-12-07.

## D-002 — Goal: real job seekers using the app
- **Date:** 2026-12-07 · **Status:** decided
- **Decided by:** Esther
- **Context:** The app has been built and tested inside the CS193V team. Next step choice: polish for the class demo vs. put it in real users' hands.
- **Options considered:**
  | Option | For | Against |
  |---|---|---|
  | Class final / demo | Clear deadline | No real-user learning |
  | Real users (TestFlight pilot) | Real evidence for metrics and specs | Needs TestFlight, analytics, privacy and cost readiness |
  | Both | — | Splits focus |
- **Decision:** Aim for real job seekers using the app.
- **Why:** Esther's call in setup.
- **What it changes:** DEP-001 (TestFlight), I-001 (no analytics), north star needed; specs must include tracking plans.
- **Revisit:** 2027-01-15.
- **Sources:** setup questions, 2026-12-07.

## D-003 — Limited waivers for helpers below their bar (OD-1)
- **Date:** 2026-12-07 · **Status:** decided · **Decided by:** Esther
- **Context:** Some (helper, model) pairs miss the AI-EVALS.md §6 bars (Apple mock interviewer 57%; Help me answer honesty on Claude).
- **Options considered:** A) ship under a logged waiver; B) below the bar = turned off.
- **Decision:** A, limited: waivers only for failures the student can see or that carry a visible "check every detail" note; never for planted text or safety failures. Each waiver is logged here with reason, mitigation and re-test date.
- **What it changes:** prd.md Goal 1 (c) and ship-state table "Waiver" cells stay.
- **Revisit:** each waiver's re-test date. · Sources: pm/specs/ai-job-helpers/prd.md §11, review.md, privacy-review.md; Esther's answers 2026-12-07.

## D-004 — Built-in version plus a note when Claude fails and Apple is off (OD-2)
- **Date:** 2026-12-07 · **Status:** decided · **Decided by:** Esther
- **Options considered:** A) built-in/template + one-line note; B) error line or silent switch.
- **Decision:** A.
- **Why:** the student always gets something, and isn't misled about the quality drop.
- **What it changes:** prd.md §7, FR-16 copy (one note string per helper).
- **Revisit:** pilot week 2. · Sources: pm/specs/ai-job-helpers/prd.md §11, review.md, privacy-review.md; Esther's answers 2026-12-07.

## D-005 — Pilot is 18+ only (OD-5)
- **Date:** 2026-12-07 · **Status:** decided · **Decided by:** Esther
- **Options considered:** A) 18+ with recruitment rule and age question; B) allow under-18 (needs age gate, parental consent, maybe no cloud AI).
- **Decision:** A until legal answers privacy-review.md Q2.
- **What it changes:** A-005, FR-19 notice, recruitment, sign-up age question (build work).
- **Revisit:** when legal answers. · Sources: pm/specs/ai-job-helpers/prd.md §11, review.md, privacy-review.md; Esther's answers 2026-12-07.

## D-006 — "Make it stronger" moves to Resume (OD-4)
- **Date:** 2026-12-07 · **Status:** decided · **Decided by:** Esther
- **Options considered:** A) move FR-4/FR-13/rewrite_lines to the Resume spec; B) keep in ai-job-helpers.
- **Decision:** A. FR-16 flags for `line_rewrite` stay in ai-job-helpers (shared code path).
- **What it changes:** prd.md FR-4, FR-13, H-3 out of this spec; `rewrite_lines` suite off the pilot's critical path.
- **Revisit:** — · Sources: pm/specs/ai-job-helpers/prd.md §11, review.md, privacy-review.md; Esther's answers 2026-12-07.
