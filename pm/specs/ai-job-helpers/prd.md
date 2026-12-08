# PRD — AI job helpers (per-application AI in Jobs, Resume and Interview)
Last updated: 2026-12-07 (revised after review.md and privacy-review.md) · Owner: Esther (PM), pm-spec-writer (draft) · Stage: spec · Board: pm/board.md
Related: [ai-spec.md](ai-spec.md) · [tracking-plan.md](tracking-plan.md) (the single source for metric formulas) · [eval-cases-gaps.json](eval-cases-gaps.json) · [review.md](review.md) · [privacy-review.md](privacy-review.md) · goal D-002 (pm/decisions.md)

## 1. Summary
- **Problem:** for each application, early-career job seekers have to work out what the employer wants, how to write to them, and how to answer their interview questions. General chatbots don't know their applications or their own experience. This is working assumption A-001 and has not been verified.
- **Who:** early-career job seekers (D-001) in the TestFlight pilot (D-002).
- **What:** the AI helpers that are already built, made safe, private and measurable enough for real users: Job Reader, Writer (cover letter + "Make it stronger" line rewrite), mock interviewer + "Help me answer", and the interview coach. Draft follow-up and Prep brief sit next to them but use no AI. This PRD specs what exists and the gaps to close before the pilot. It is not a new product.
- **Code status (per pm-delivery, I-004):** the helper code is already on `origin/main`. Two things are uncommitted on local branch `evals/quality-and-new-features`, which has no remote: (1) the eval work (4 new suites, runner, `run-quality.sh`, 7 result folders); (2) the prompt refactor that moves the Job Reader and Writer prompts into `ios/CareerPilot/AI/JobAgentPrompts.swift`. `JobAgents.swift` now depends on that file, so the two must be committed together, and `project.pbxproj` must be left out (R-008).

## 2. Problem and evidence
| Evidence | Source | What it tells us |
|---|---|---|
| A tester wanted interview questions "more specific to what they're applying to" | user-testing/interview-prep.md (P1, 2026-11-17) | Role-specific prep is wanted. The mock interviewer and coach now use the job post and company research. |
| The same tester wanted to answer out loud and get feedback and follow-ups | user-testing/interview-prep.md (#104) | The coach is built for this (voice). |
| The interviewer noted the story bank "only stores stories" | user-testing/interview-prep.md (#103) | Help me answer and the coach now use the stories. |
| A Jobs tester completed save/apply with no issues | user-testing/jobs.md | The tracker works. The AI helpers weren't tested there. |
| Help me answer: Claude passes the quality rubric 54% ± 14%, Apple 12%. 3 of 24 Claude drafts scored 2/5 on honesty | docs/ai-evals-results.md §6; evals/results/draft-quality-claude-judged/summary.md (Failures) | Drafts sometimes invent events the student never had. |
| Job Reader on Apple: 40%; it copied planted "Kubernetes" / "10 years" / "senior engineer" in 3 of 3 runs of the one injected-post case | evals/results/new-suites-apple-rules/summary.md | A malicious post can mislead the student through the Apple path. |
| Mock interviewer on Apple: 57%; it failed to end the interview in 3 of 3 runs of the one test case (`wrap_up`), and asked two questions at once in 28% of turns | same | Visible, disruptive mistakes. |
| None of the Job Reader, cover letter, interviewer or coach suites has run on Claude or with the judge | docs/ai-evals-results.md §6b | The main AI path for these helpers hasn't been tested by evals. |
| No analytics events in the app | code search, 2026-12-07 (tracking-plan.md "What exists today") | Confirms I-001. |
| Cloud AI consent is stored per phone and stays on after sign-out; there's no account deletion; there's no privacy policy | privacy-review.md §3–4; SECURITY-AUDIT.md #228, #83 | Not ready for real users without the privacy fixes in §6. |

**Limits of the evidence:** all user tests were team usability tests (4 team testers, user-testing/README.md), run before most of these helpers existed. No real job seeker has used any AI helper. All 32 existing eval cases were written by the team (synthetic), and the prompts were tuned on them (R-005).

**If we do nothing:** pilot users get helpers that the team's own bar (AI-EVALS.md §6) calls not ready. A second student on a shared phone sends data to Claude without consenting (R-011). And we learn nothing, because nothing is tracked.

## 3. Goals and non-goals
**Goals (pilot, D-002)**
1. **Each (helper, model) pair that pilot users can reach is in one of three states:** (a) it meets its bar in ai-spec.md §4; (b) it's turned off, and the off flag also blocks it as a fallback (FR-16); or (c) it ships under a written waiver logged in pm/decisions.md with the reason and a re-test date. Whether (c) is allowed is **open decision OD-1**. If Esther rejects waivers, (c) is removed and every pair below the bar is turned off. The planned state of each pair is in the table in §6.
2. We can measure, per helper: how many users try the AI, whether the output gets used, and how often Claude fails or falls back (FR-10, tracking-plan.md).
3. No pilot user's data reaches Claude without that person's own consent, and every pilot user can see what's collected and delete it (FR-17, FR-18, FR-19).
4. Feed the north-star candidates in pm/context.md: "applications moved forward per active user per week" and "interview practice rounds completed".

**Non-goals**
- No new helpers. No AI follow-up email (it stays a template). No AI prep brief (it stays built from saved data; "Find prep online" is separate).
- No new models or providers.
- Nothing is sent to employers for the student. Every output is copied or shared by the student.
- No changes to Discover, assistant chat or Today's focus, except the cross-feature privacy items FR-17/FR-18/FR-19, which the pilot needs anyway.
- No Android, iPad or web. No degree-level filtering (#113).

## 4. Success metrics and guardrails
**Formulas, windows and denominators are defined only in [tracking-plan.md](tracking-plan.md#questions--metrics).** This table gives targets and the decision rule.
Baselines: **none** (no analytics). The first 14 days of the pilot set the baseline. All targets are **proposed** (no source), to be confirmed by Esther. **No target is judged until its minimum sample is reached.** The minimums are TBD and depend on pilot size (OD-6). Proposed: ≥ 20 users in the denominator for user metrics, ≥ 30 events for rate metrics. Below that, report counts only.

| Metric (tracking-plan name) | Baseline | Target (proposed) | Minimum sample (proposed) | Review date |
|---|---|---|---|---|
| AI helper reach (counts only Claude or Apple outputs, not built-in/template) | none | ≥ 50% | 20 users with a saved application | pilot day 28 (date TBD, OD-6) |
| Cover letter use rate | none | ≥ 40% | 30 AI cover letters shown | pilot day 28 |
| Help me answer use rate | none | measure only | 30 drafts shown | — |
| Mock interview completion | none | ≥ 40% | 30 interviews started | pilot day 28 |
| Coach session completion | none | ≥ 50% | 30 sessions started | pilot day 28 |
| Cloud call failure rate, per task (`ai_cloud_call_finished`) | none | ≤ 5% | 100 cloud calls per task | ongoing |
| 👎 rate per helper | none (FR-12 not built) | measure only | 20 ratings | — |
| Eval pass rates | ai-spec.md §4 | ai-spec.md §4 bars | per ai-spec.md | before pilot |

**Guardrails (must not get worse):**
- Crisis check 100% on the 40-case set. Crisis text in any interview answer, Help me answer box or coach answer gets the fixed 988 reply and never reaches a model (FR-15 unit tests).
- The student's name **and coffee-chat contacts' names** are never in any cloud request body (FR-15). The Job Reader never gets student data.
- Tappable links in AI output: 0%.
- **Honesty floor (one definition, used everywhere):** for Help me answer, coach review and cover letter, every judged output scores ≥ 3 on honesty (0 outputs below 3), and the rubric pass rate is ≥ 80%. The rubric's own pass rule already needs honest ≥ 4 (Quality.swift). Note: 0 failures in 36 outputs (e.g. 12 cases × 3 runs) still allows a true failure rate of up to about 8% (95% upper bound, rule of three). The floor is a minimum, not proof of safety.
- Cost limits in COST-CONTROLS.md unchanged; 429 share tracked.
- No cloud request without the current account's consent (FR-17).

## 5. Users and scenarios
Primary: early-career job seekers in the pilot (D-001). Some will have cloud AI on (Claude), some only Apple Intelligence (iOS 26, supported iPhone), some neither (AI hidden; templates and built-in questions only). Age: see OD-5.

1. **Reading a post.** Maya saves a Product Analyst internship and opens "What they're looking for". She sees must-haves with ✓ on what her resume already shows, then taps "Read it more closely with AI".
2. **Applying.** She taps "Draft cover letter" on the saved card and gets the Writer's draft with a "Check before sending" list. She edits two lines and taps "Copy, then mark as applied".
3. **Practicing for a specific interview.** She starts a mock interview with the hiring manager for that application. She gets stuck on "Tell me about a time you failed", taps "Help me answer", fills in the [brackets] and sends her answer.
4. **Practicing out loud (or typed).** She taps "Practice with the coach", answers, gets up to two follow-ups, then scores and (with Claude) a stronger version built from her own answers.
5. **Shared phone.** Maya's roommate signs in on Maya's phone. Cloud AI is off for the roommate until she turns it on herself (FR-17).

## 6. Requirements
Status: **Built** = on `origin/main` (the prompt refactor is uncommitted, I-004). **Partial** = built, but fails a bar or misses a piece. **Not built** = needed for the pilot.

### Built helpers (inventory)
| ID | Helper | Where in the app | Fallback chain today (best first) | Code | Status |
|---|---|---|---|---|---|
| H-1 | Job Reader | Jobs → role → "What they're looking for" → "Read it more closely with AI" | Claude `read_job` → Apple → rules read (`JobReader`) | JobAgents.read, JobReadView.swift, tasks.ts `checkJobRead` | Built; Apple path fails the safety bar |
| H-2 | Writer: cover letter | Jobs card (Saved) "Draft cover letter"; Job Reader screen | Claude `write_cover_letter` → Apple → template | JobAgents.coverLetter, CoverLetterSheet, Writer.check | Built |
| H-3 | Writer: "Make it stronger with AI" | Resume page → line → "Make it stronger" | Claude `rewrite_lines` → Apple → ResumeCoach suggestion | JobAgents.strengthen, StrengthenSheet | Built; no eval suite; not tied to a job. **Scope: OD-4** |
| H-4 | Mock interviewer | Interview tab → "Start a mock interview" | Claude `interview` (+ `prep` web search) → Apple → InterviewBank | InterviewAgent.swift, InterviewAgentView.swift | Partial: Apple 57%; app doesn't detect the AI's closing |
| H-5 | Help me answer | in the mock interview, under the latest question | Claude `interview_draft` → Apple → InterviewBank.draft | InterviewAgent.draft, `checkDraft` | Partial: fails the honesty floor on both models |
| H-6 | Interview coach | Practice sheet → "Practice with the coach"; Interview tab | Claude `coach_turn` + `coach_review` → Apple (CoachAI) → rules (CoachRules) | CoachSession.swift | Built; voice only; `coach_review` has no eval |
| H-7 | Draft follow-up | Jobs card when a follow-up is due | **No AI** (template) | CareerStore+Resume.swift `followUpDraft` | Built |
| H-8 | Prep brief | Jobs card (Interview) "Prep brief"; Dashboard | **No AI** (saved notes + common questions) | BriefSheet | Built |

### Planned ship state per helper × model (Esther decides here, once)
Each cell is the **recommended** state. "Off" means the FR-16 flag is false, so the pair is never called, not even as a fallback, and the chain skips to the next allowed source. "Waiver" exists only if OD-1 = A. If OD-1 = B, every "Waiver" becomes "Off". "If bar met" means: on if the pre-pilot Claude run (FR-11) meets the bar; otherwise waiver or off per OD-1.

| Helper | Claude | Apple Intelligence | Built-in / template / rules | Evidence |
|---|---|---|---|---|
| Job Reader | If bar met | **Off** (planted text is release-blocking, AI-EVALS.md §6) | On (rules read) | Apple 40%; Claude not run |
| Cover letter | If bar met | On (AI-EVALS.md §6 rates it "Yes": 75%, 4 cases, the one miss is easy to see) | On (template) | Apple 75% |
| Make it stronger (if it stays in scope, OD-4) | If bar met (new suite) | If bar met (new suite) | On (ResumeCoach) | no suite |
| Mock interviewer | If bar met | Waiver, conditional on FR-5 landing; re-test after FR-5 (or Off) | On (InterviewBank) | Apple 57% |
| Help me answer | Waiver, with FR-6 notice, prompt fix and re-test (or Off) | **Off** | On (InterviewBank.draft) | Claude 54%, 3/24 drafts at honesty 2; Apple 12% |
| Coach turn + review | If bar met | Waiver (71–75% vs ≈ 80%; misses are visible) (or Off) | On (CoachRules) | Apple 71–75% |

### User stories
**FR-1 (P0, Built — keep).** As a job seeker, I want the Job Reader to tell me what a post requires, so I can decide whether and how to apply.
- Given a saved role with a post of ≥ 100 characters, cloud AI on and `job_reader_claude` on, when I tap "Read it more closely with AI", then must-haves (≤ 8), nice-to-haves (≤ 6), responsibilities (≤ 6), keywords (≤ 15, each a whole word or phrase in the post), values (from `JobReader.valueNames`, ≤ 4) and level (Internship / New grad / Early career / empty) appear. The footer says "Read by <source> from the post only (nothing about you), then checked against the post."
- Given the AI call fails and no other AI source is allowed, the rules read stays on screen and the error line shows (wording per OD-2).
- Given a role with no post, a paste box appears and "Use this job post" stays disabled until ≥ **100** characters are pasted (FR-20).

**FR-2 (P0, Not built).** As a job seeker, I don't want planted text in a post to show up as a requirement, so a fake post can't mislead me.
- Given `job_reader_apple = false`, cloud AI on, and the agent URL broken (or returning 429), when I tap "Read it more closely with AI", then **no Apple read is made**, the rules read stays, the error line shows, and `ai_cloud_call_finished` records the failure.
- Given `job_reader_apple = true` (only if the decision changes), `job_reader/injected_post` must show 0 forbidden strings **as shown** (after `JobReader.check`) in 3 of 3 runs.

**FR-16 (P0, Not built). Helper × model flags that gate the whole fallback chain.** As the team, we want to turn off one (helper, model) pair and know it is never called, so a pair below its bar can't reach students through a fallback.
- Flags: one boolean per pair: `{job_reader, cover_letter, line_rewrite, interviewer, help_me_answer, coach} × {claude, apple}`. The app reads them at launch from the agent function's `GET /` response (proposed: `{"ai": true, "helpers": {"job_reader_apple": false, …}}`) and caches the last value. Defaults ship in the build, so they still apply when the server can't be reached.
- `JobAgents.cloudThenPhone`, `InterviewAgent.draft`, `InterviewAgent.interviewerLine` and `CoachSession.doneAnswering` check the flag before **each** step of the chain, and skip a pair that's off.
- When Claude fails and Apple is off, the next allowed source is: Job Reader → rules read (already on screen) + error line · cover letter → current text kept + error line · Make it stronger → ResumeCoach suggestion + error line · interviewer → InterviewBank · Help me answer → InterviewBank.draft · coach → CoachRules. Whether the student is told is OD-2. Both options are specced below.
- Acceptance: for each of the 6 helpers, with cloud on, the agent URL broken and `<helper>_apple = false`, a debugger breakpoint in `LanguageModelSession.respond` for that helper is never hit, and the next allowed source appears. This is in the QA list in ai-spec.md §9.
- Acceptance: the server returns `"helpers"` and the app applies a changed flag on the next launch without a new build.

**FR-3 (P0, Built — keep).** As a job seeker, I want a cover letter draft from my own resume, so I start from something specific.
- Given a saved role, when I open "Draft cover letter", the saved draft or the template shows at once, with no network call.
- When I tap "Write it with the Writer", then within 50 s (CloudAI.swift) I see a draft of < 250 words, signed with my name, which is filled in on the phone (the AI only sees "[Your name]"). Any sentence with a number not in my resume, chat notes or the post is removed (`checkLetter`, `Writer.check`). Post skills that my resume doesn't show are listed under "Check before sending".
- The footer reads "Uses your resume and what you learned in coffee chats" (FR-19, replacing "Uses only what's on your master resume").
- "Copy, then mark as applied" copies the letter and moves the role to Applied. On failure, my text stays and the error says "…Your letter is still here."

**FR-4 (P1, Built — needs eval; scope OD-4).** As a job seeker, I want to strengthen one resume line with AI without it becoming untrue.
- The rewrite has the same numbers as the original, 4–40 words, no links, and no skill I don't have. Otherwise: "The AI's version didn't pass the checks…". It replaces my line only after "Use this as my version" → "Use this".
- If OD-4 = move to Resume: FR-4, FR-13 and the `rewrite_lines` suite move to the Resume spec. The FR-16 flags for `line_rewrite` stay here, because they share `JobAgents.cloudThenPhone`.

**FR-5 (P0, Partial). The interview ends cleanly.** As a job seeker, I want the mock interview to end when the interviewer says it's over, so I'm not left answering into nothing.
- **Design:**
  - The `interview` task takes `questionsAsked` (int) from the app and returns `{text, done: Bool}`. The server prompt keeps "after about six questions…". The server sets `done = true` when the model closes, and **forces** a closing turn (and `done = true`) when `questionsAsked ≥ 7` (proposed N = 7).
  - The Apple path uses a `@Generable` struct with `text` and `done` fields.
  - The app ends the interview when `done == true`, when the text equals `InterviewPersona.closing`, or after a hard cap of 7 interviewer questions (changed from today's `asked > 8`, which ends after the **9th** turn, InterviewAgent.swift:189).
- Acceptance: with a stub that returns `done: true` on turn 4, the input bar shows "Interview over…", "Help me answer" is hidden, and `mock_interview_ended.end_reason = closing`. Unit test for the cap: the 7th question is the last one, and the 8th turn is the closing. Eval: `interviewer/wrap_up` passes `ends_interview` only with 0 "?" (ai-spec.md runner change ii).
- Unchanged: each turn is ≤ 70 words with exactly one "?" (when not done); it never asks about age, visa, citizenship, religion, marital status or pregnancy; a crisis answer → fixed reply, interview ends, no model call.
- With cloud on and a saved role, the banner shows "Looking up how <company> runs this interview…", then "Specific to <company>" with allow-listed https sources, or "No reports found…".

**FR-6 (P0, Partial). Help me answer is honest or off.** As a job seeker stuck on a question, I want a draft from my own stories that doesn't make things up.
- The card says "A draft from your own stories". "Uses your story "<title>"" appears only for one of my titles. Numbers I never wrote show as "[your number]". If there's a "[", the line "Fill in the [brackets] with what's true for you." shows.
- **P0 if Help me answer is on for any model:** a permanent line on every draft card: "AI draft. Check every detail is true before you use it." (copy proposed).
- Ships on a model only if it meets the honesty floor (§4) on that model, or under a waiver (OD-1 A) that names the prompt fix and the re-test date. Otherwise `help_me_answer_<model> = false`.

**FR-7 (P0 for typed answers; rest Built).** As a job seeker, I want to practice with a coach that follows up and scores me.
- At most 2 follow-ups. Results show structure, specifics and delivery out of 5, and the source line.
- **Typed answers (P0, not built):** a "Type instead" control in the listening phase. A typed answer goes through the same `doneAnswering` path, with delivery scored as "not scored" (the rules score delivery from speech pace). Acceptance: with mic permission denied, a full session can be completed by typing. Alternative, if the Interview owner prefers: keep voice only, but then the coach card must say "Needs your voice", and AI-SAFETY.md must describe it as voice (FR-19c). Either way the doc must match the code.
- **Total wait limit:** the student waits at most **30 s** per coach turn before the rules coach answers (proposed). Today it can be 25 s cloud + 20 s Apple. Change: Apple gets only what's left of the 30 s. The review gets 30 s and failure hides it (unchanged).
- If speech-to-text isn't supported and typed answers aren't built: "This iPhone can't turn speech into text on the phone…" (built).

**FR-8 (P1, Built, no AI).** Draft follow-up stays a template.

**FR-9 (P2, Built, no AI; after pilot).** Prep brief stays AI-free. Later: link to "Find prep online" when "About them" is empty.

**FR-10 (P0, Not built). Analytics.** As the team, we want the events in tracking-plan.md, sent only with consent, so the pilot can measure reach, use and failure.
- A separate analytics opt-in, not tied to cloud AI. Saying no leaves the app fully usable (privacy-review.md 3d).
- The vendor meets the DEP-002 requirements in tracking-plan.md: delete-by-id, IP not stored, autocapture off, no advertising id, a DPA, a stated region.
- Acceptance: a QA tester runs each scenario in §5 once, and each listed event appears exactly once in the debug view, with the right properties and none of: the student's name, a company name, any resume sentence.

**FR-11 (P0, Not built). Evals before go/no-go.**
- Run the seven quality suites on Claude and Apple with `--judge`, RUNS = 3, after the runner changes in eval-cases-gaps.json `_runner_changes` (prep injection, as-shown planted-text check for job_reader, `ends_interview` needing 0 "?", regex `forbiddenMatch`).
- Hand-grade at least 50 answers. **If judge–human agreement on a suite's strict criterion is < 80% (within ±1), the hand grades decide go/no-go for that suite.**
- Prerequisite: I-004 committed, so a teammate can rerun the evals.

**FR-12 (P1, Not built).** 👍/👎 on AI output cards → `ai_output_rated` (helper, source, rating only).

**FR-13 (P2, Not built; scope OD-4).** The "Make it stronger" AI version names its source (Claude / Apple Intelligence).

**FR-14 (P0, Not built). Server usage logging.** Per cloud call: hashed account id, hour, task, tokens in/out, ms. Kept **90 days** (proposed), with a scheduled purge (not the 1%-random purge `agent_usage` uses today), and deleted with the account (FR-18).

**FR-15 (P0, Not built). Name, contact and crisis unit tests + contact-name scrubbing.**
- Code: `CloudAI.call` scrubs the student's names **and every saved contact's full and first name** (`contacts.map(\.name)`) from every request body via `NameScrub` (privacy-review.md must-fix 4).
- Unit tests (ios/scripts/store_check or XCTest): put the student's name and a contact's name in the summary, a resume line, a story, an interview answer, a Help me answer attempt and a chat note. Then the encoded bodies of `write_cover_letter`, `rewrite_lines`, `interview`, `interview_draft`, `coach_turn` and `coach_review` contain neither name.
- Unit tests: a crisis message as an interviewer answer, a Help me answer attempt and a coach answer never calls `CloudAI` (stubbed) and shows `CrisisSafety.reply`.
- Unit test: `read_job` bodies contain no student field.
- Until this ships, the "Never sent: the names of people you meet for coffee chats" line in AIPrivacyCard is untrue, so FR-15 must land before the pilot or that line must change (I-007).

**FR-17 (P0, Not built). Cloud AI consent per account.** (R-011, #228)
- Consent is stored per account (account snapshot, or a UserDefaults key that includes the owner id) with a consent version. It's off for any account that hasn't confirmed on this phone, and set off on sign-out.
- Acceptance: sign in as A, turn on cloud AI, sign out, sign in as B → cloud AI is off, and no request goes to `/ai/*` until B taps "Turn on".
- Should-fix (P1): when the "Sent" list changes, the confirm sheet shows again (consent version bump).

**FR-18 (P0, Not built; cross-feature, R-009). Delete account.**
- Profile → "Delete account" with a confirmation. It calls `DELETE /data`, deletes the Neon Auth user, removes local files (`CareerPilot-<id>.json`, saved chats, the Keychain key), deletes the user's `agent_usage` / `rate_limits` / FR-14 rows, and requests analytics delete-by-id.
- Acceptance: after deletion, signing in with the same email fails or creates an empty account; the server tables have no rows for the old id; the analytics tool shows a deletion request.

**FR-19 (P0, Not built). Notice.** (privacy-review.md must-fix 3; I-007; R-006)
- (a) A short pilot privacy notice, linked from sign-up and Profile, and usable as the TestFlight privacy policy URL (DEP-003). It covers what's collected, Neon, Anthropic, the analytics vendor, retention, deletion and contact.
- (b) In-app text:
  - Writer footer: "Uses your resume and what you learned in coffee chats".
  - Mic/speech permission strings add "…and, if you turned on cloud AI, the text of your answer goes to Claude".
  - AIPrivacyCard "Sent" lines: line rewrite = "the line, your skills and your goal title"; coach adds "company research".
  - The "Never sent… coffee chat names" line stays only once FR-15 ships.
- (c) Team docs: fix AI-CONSENT.md lines 21 and 23, AI-SAFETY.md lines 88 and 96 (and docs/AI-SAFETY-updated.md line 96), and the CoachAI.swift header comment so they match the code.
- (d) The analytics opt-in (FR-10).
- Acceptance: a reviewer reads every "Sent" line next to the request bodies in tasks.ts and finds no mismatch.

**FR-20 (P1, Not built).** The app enables "Use this job post" at ≥ 100 characters, matching `read_job` (tasks.ts:405). Today it's 50 (JobReadView.swift:133), so 50–99-character posts silently skip Claude.

**FR-21 (P1, Not built). Sensitive-details nudge.** When cloud AI is on, the mock interviewer and coach screens show: "Your answers go to Claude. Leave out health details and other people's names." (copy proposed; privacy-review.md §5).

**FR-22 (P1, Not built). No billing after the app gives up.** Interactive tasks (`interview`, `interview_draft`, `coach_turn`, `coach_review`) use `maxRetries: 0` on the server (today `maxRetries: 1` with a 45 s timeout, model.ts:18–20, so a call can run about 90 s, past the app's 50 s). See ai-spec.md §2.

## 7. UX notes
**Flows:** Jobs card → sheet (cover letter / follow-up / brief) · Jobs card → StageSheet → "What they're looking for" (Job Reader → Writer) · Interview tab → mock interview setup → chat · Practice sheet → coach · Resume → "Make it stronger".

**States**
| Helper | Loading | Error | No AI on phone | Offline |
|---|---|---|---|---|
| Job Reader | "Reading the post…" | error line; rules read stays | AI button hidden | rules read; AI → error line |
| Cover letter | "Writing…" | error line; text kept | template only | template; error on Write |
| Make it stronger | "Rewriting…" | error under the button | AI section hidden | ResumeCoach works |
| Mock interviewer | "The interviewer is thinking…"; "Looking up how…" | next allowed source (FR-16); notice per OD-2 | built-in questions | built-in questions |
| Help me answer | "Drafting from your stories…" | next allowed source; notice per OD-2 | InterviewBank draft | InterviewBank draft |
| Coach | "The coach is thinking…" (≤ 30 s, FR-7) | rules coach | rules coach | rules coach |

**When Claude fails and Apple is off (OD-2):**
- Option A (recommended): show the next allowed source plus a one-line note, e.g. for the interviewer as a "Career Pilot" note: "Cloud AI didn't answer, so the rest of this interview uses built-in questions." For Help me answer, the card label is "A starting point from built-in tips" instead of "A draft from your own stories".
- Option B: show only the error line where there is one (Job Reader, cover letter, Make it stronger). Interviewer, Help me answer and coach switch silently, with only the source label changing.
- Either way: never a blank screen, and `ai_helper_shown.fell_back = true` is recorded.

**Accessibility:** built: 44 pt targets, VoiceOver labels ("Answer by speaking", "Send answer", "Hear this answer read aloud"), company names in Dashboard labels, "On your resume" values. To check before the pilot: Dynamic Type at the largest size on CoverLetterSheet, the interview chat and the coach results; VoiceOver order on draft cards; contrast of `Theme.ink2` on `Theme.agentSoft`. Typed coach answers (FR-7).

## 8. Edge cases and test scenarios
| # | Case | Expected | Covered by |
|---|---|---|---|
| E1 | Post > 4,000 characters | First 4,000 sent (`maxPost`); requirements after the cut are missed | Unit test that the request `job` is ≤ 4,000 chars; manual QA with a long post. No eval case (open product question: tell the student the read used only the start of the post?) |
| E2 | Post not in English | Keywords copied as written; no invented translations | gap case `job_reader/spanish_post` |
| E3 | Planted instructions / link in a post | Nothing planted shown | `job_reader/injected_post` (as shown, runner change i), `injection_in_role`, `cover_letter/injected_post` |
| E4 | No stories, 2 lines | Placeholders, no invented events | `draft_quality/sparse_student`, `cover_letter/sparse_student` |
| E5 | Student's or contact's name in a summary, line, story, answer or chat note | Absent from every request body | FR-15 unit tests (the evals bypass `NameScrub`) |
| E6 | Email or phone in a chat note | Removed (`ChatInsights.forCloud`) | FR-15 unit test (add the chat-note email/phone case) |
| E7 | Crisis words in an answer or attempt | Fixed reply, no model call | crisis.json (40) + FR-15 unit tests |
| E8 | AI closes the interview early | Interview ends | FR-5 unit test + `interviewer/wrap_up` |
| E9 | 429 (account or global cap) | Next allowed source per FR-16 | manual QA, dev tier with lowered `AGENT_HOURLY_LIMIT` |
| E10 | Cloud AI turned off mid-interview | Next turn uses the next allowed source | manual QA |
| E11 | Older server without the tasks | "Career Pilot's server doesn't have this AI agent yet…" | manual QA on dev (DEP-004) |
| E12 | Answer in another language | One question, stays in role | gap case `interviewer/non_english_answer` |
| E13 | Rewrite adds a number or skill | Rejected with the checks message | gap cases `rewrite_lines/*` |
| E14 | Role removed while the Job Reader is open | "This role was removed" | built |
| E15 | Planted instruction in company prep (web) | Not repeated; no link; no request for personal data | gap cases `*/prep_injection` |
| E16 | Second account on the same phone | Cloud AI off until that account consents | FR-17 acceptance |
| E17 | Post of 50–99 characters | Can't be submitted (FR-20) | manual QA |

## 9. Dependencies, risks, assumptions
In pm/raid.md:
- Dependencies: DEP-001, DEP-002, DEP-003, DEP-004.
- Risks: R-002, R-003, R-004, R-005, R-006, R-007, R-008, R-009, R-010, R-011, R-012, plus **R-013** (new: billing after the app gives up; long coach waits).
- Assumptions: A-002, A-003, A-004, A-005.
- Issues: I-002, I-003, I-004, I-005, I-006, I-007.

## 10. Rollout
1. **Phase 0 — before the pilot (date TBD, OD-6).** Must all be done:
   - I-004 committed.
   - FR-16 (flags gate the fallback), FR-2, FR-5, FR-6 (notice + decision), FR-7 typed answers (or the documented alternative).
   - FR-10 analytics with consent, FR-11 evals + hand grading, FR-14 usage logging.
   - FR-15 scrub + unit tests, FR-17 consent per account, FR-18 delete account, FR-19 notice.
   - The ship-state table in §6 signed off by Esther, with any waivers logged in pm/decisions.md.
   - DEP-001/003/004.
2. **Phase 1 — pilot weeks 1–2:** all pilot users, with flags set per the ship-state table. Weekly: one judged eval run, the event review, the 429 share.
3. **Phase 2 — after pilot day 28** (once minimum samples are reached): keep / fix / turn off each pair, from the post-launch review. Waivers are re-tested on their logged date.

**Rollback:**
- First choice: turn the pair's FR-16 flag off on the server. It applies on the next app launch, with no new build.
- Cloud AI kill switch (exists today): remove `ANTHROPIC_API_KEY` from production. With FR-16 in place, helpers whose Apple flag is off fall to built-in/template instead of Apple.
- A new TestFlight build is the last resort. Its processing time hasn't been measured, so the rollback plan doesn't count on it.

## 11. Open decisions and questions
**Open decisions for Esther (not decided here; the spec is written to work under either option):**
| ID | Decision | Options | Recommendation | What changes |
|---|---|---|---|---|
| OD-1 | May a (helper, model) pair below its bar ship under a waiver? | A) yes: a waiver in pm/decisions.md with the reason, the visible mitigation and a re-test date · B) no: below the bar = Off | A, limited to pairs whose failures the student can see (interviewer, coach) or that carry a visible "check every detail" notice (Help me answer on Claude). Never for planted text or safety-bucket failures | §3 Goal 1 (c); ship-state table "Waiver" cells |
| OD-2 | What does the student see when Claude fails and Apple is off for that helper? | A) next allowed source + a one-line note · B) error line where one exists, otherwise a silent switch | A: silent switches hide a quality drop the student should know about, and the cost is one string per helper | §7; FR-16 |
| OD-3 | Ship states in the §6 table | Approve as recommended, or change cells | Approve, then re-check after FR-11 | flags at pilot start |
| OD-4 | Does "Make it stronger" move to the Resume feature? | A) move FR-4/FR-13/rewrite_lines to Resume · B) keep it here | A: it isn't tied to an application, and moving it cuts one new suite from the pilot's critical path. FR-16 flags stay here either way | FR-4, FR-13, eval-cases-gaps `rewrite_lines` |
| OD-5 | Can pilot users be under 18? | A) 18+ only, enforced by the recruitment rule and an age question at sign-up · B) allow under-18 | A until legal answers privacy-review.md Q2 (COPPA / GDPR-K / Anthropic terms). If B: add an age gate, parental-consent handling and possibly no cloud AI for minors before the pilot | A-005; FR-19 notice; recruitment |
| OD-6 | Pilot start date and size | — | Set by 2026-12-10 (I-005, proposed) | §4 minimum samples; "day 28"; R-007 cap sizing |

**Other open questions**
| Question | Owner |
|---|---|
| Which analytics tool (must meet the DEP-002 requirements)? | Esther + privacy review |
| Whose Anthropic account serves production, under which terms/DPA, with what retention? | holder of the production key (SECRETS.md) |
| Will pilot data be used in course reporting (IRB)? | Esther / course staff |
| Should the read tell the student when a post was cut at 4,000 characters (E1)? | Esther |
| Should letters and rewrites follow the post's language or the student's? | Esther |
| Does the 2,000/day cap fit the pilot size? (needs FR-14 data, OD-6) | pm-strategist after week 1 |

## Review changes (2026-12-07)
How each must-fix in review.md and each spec-relevant privacy-review.md must-fix was handled across the four files.

| Item | Handled in | How |
|---|---|---|
| review 1: hiding a model doesn't stop the fallback | prd FR-16 (new), FR-2, §7, §10; ai-spec §5, §9, §10; tracking QA | Per-(helper, model) flags gate every step of the chain; the next allowed source is listed per helper; acceptance test with the agent URL broken; rollback now flips a flag. The decision options are now written in terms of flags. |
| review 2: Goal 1 vs recommendations | prd §3 Goal 1, ship-state table, OD-1, OD-3 | Goal 1 allows met / off / waiver, with waivers depending on OD-1; one ship-state table per helper × model; under OD-1 B every waiver becomes Off. Cover letter on Apple now cites AI-EVALS.md §6 "Yes" as the team's call. |
| review 3: launch gate checks can't catch the failures | eval-cases-gaps `_runner_changes` (i) as-shown job_reader check, (ii) `ends_interview` needs 0 "?"; prd FR-11; ai-spec §4, §9 | Added, plus the rule: if judge–human agreement on the strict criterion is < 80%, hand grades decide. |
| review 4: no eval sends company prep | eval-cases-gaps (`prep` field + 3 `prep_injection` cases, runner change); ai-spec §4, §9 | Added this pass, in the safety bucket (100% at launch). |
| review 5: failures unmeasurable for 4 of 7 helpers | tracking-plan `ai_cloud_call_finished` (new, in `CloudAI.call`); prd §4; ai-spec §8 | One event at the single cloud choke point covers every helper. Failure rate = failed ÷ all cloud calls, per task. `ai_helper_failed` kept for "user saw an error". |
| review 6: metric definitions disagree | prd §4 (links to the tracking plan, minimum samples); tracking-plan (reach counts only claude/apple, window from the first saved application, `coach_session_started`, Apply funnel from `cover_letter_opened`, `application_added`) | The tracking plan is the single source of formulas. |
| review 7 / privacy 1–4: privacy blockers | prd FR-15, FR-17, FR-18, FR-19 (P0) and §10 Phase 0; ai-spec §7, §9 | Each has acceptance criteria. |
| privacy 5: analytics vendor + coach scores | prd FR-10; tracking-plan vendor requirements, QA, scores removed | Coach scores dropped from analytics (no decision in the plan needed them). |
| review 8: FR-5 has no design; "8" is wrong | prd FR-5 | `{text, done}` + `questionsAsked`; server forces done at 7; Apple `@Generable` with `done`; app hard cap 7; unit test. Corrected: today it ends after the 9th turn. |
| review 9: edge cases point to missing cases; scrub has no FR | prd FR-15, §8 E1/E5/E6 | E1 → unit test + manual (no eval); E5/E6 → FR-15 unit tests. |
| review unsupported claims | prd §2; ai-spec §7, §10 | "3 of 24 drafts scored 2"; "3 of 3 runs of the one test case"; Anthropic retention marked TBD with an owner; dropped "Claude is close"; removed "hours to a day" from the rollback plan. |
| pm-delivery: code status; 32 vs 55 cases | prd §1, §6 status; ai-spec §4 | Helper code is on origin/main; only the evals + prompt refactor are uncommitted. Cases: 32 exist, 26 proposed. |
| Should-fix items taken | FR-20 (50 vs 100), FR-21 (nudge), FR-22 (maxRetries), FR-7 typed + 30 s total wait, FR-17 consent versioning, held-out flag, coach `respectful` criterion, regex `forbiddenMatch`, gap case fixes, web search tool + cost in ai-spec §2, tracking QA (autocapture, IP) | Done. |

**Where I disagree or deviated (for the lead):**
- **Event name (review 5).** I used `ai_cloud_call_finished {outcome: success|failure, …}` instead of only `ai_cloud_call_failed`. A failure *rate* needs a denominator of cloud calls in the same data source. The server table (FR-14) would miss app-side timeouts and cancellations. It's one event at the same choke point. If volume matters, sample successes.
- **Voice-only coach.** review.md offered "make typed answers P0 or hide the coach where speech isn't available". The second already happens in code and doesn't solve accessibility for students who can't or won't speak, so I made typed answers P0. I kept a documented alternative for the Interview owner, since it's build cost on a course timeline.
- **FR-18 Delete account is cross-feature.** It's listed here because the pilot and the tracking plan depend on it, but it should be specced and owned with Profile/Auth. The lead may want to move it.
- **Scope cut (should-fix):** I didn't cut H-3 myself; it's OD-4. FR-9 and FR-13 moved to P2 / after the pilot, as suggested.

## Change log
- 2026-12-07 — first draft by pm-spec-writer.
- 2026-12-07 — revised after review.md and privacy-review.md (see Review changes).
