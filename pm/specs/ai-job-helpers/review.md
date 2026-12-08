# Review — ai-job-helpers (prd.md, ai-spec.md, tracking-plan.md, eval-cases-gaps.json) — 2026-12-07
Reviewer: pm-critic · Privacy findings are in [privacy-review.md](privacy-review.md); the ones that block launch are repeated in Must fix item 7.

Verdict: **ready with fixes.** Problem, evidence limits, inventory and fallbacks are grounded in the code and are honest. Must-fix items 1–4 change what "ready for pilot" means, so they need to be resolved before build briefs are written. The rest can be fixed in the same pass.

What I checked against the source: CloudAI.swift, JobAgents.swift, JobReadView.swift, InterviewAgent.swift, CoachSession.swift, NameScrub.swift, ChatInsights.swift, Writer.swift, AIPrivacyCard.swift, server/agent/src/{index,model,tasks}.ts, evals/Sources/CareerPilotEvals/{main,Quality,Cases}.swift, evals/cases/*.json, evals/results/{new-suites-apple-rules,draft-quality-claude-judged}/summary.md, docs/ai-evals-results.md §6–6b, AI-EVALS.md §3 and §6, SECURITY-AUDIT.md, user-testing/interview-prep.md. Most cited facts are correct. The exceptions are listed below.

## Must fix (blocks next stage)

1. **Hiding a helper "for a model" won't stop that model from answering, because every helper falls back automatically.** — prd.md FR-2, §10 "Flags"; ai-spec.md §10 Q1–Q2.
   Code: `JobAgents.cloudThenPhone` (JobAgents.swift:21–30) moves to Apple Intelligence whenever the Claude call fails. That includes a timeout, a 429 from the per-account or 2,000/day global cap, and every post of 50–99 characters, which the server rejects (see Should fix). `InterviewAgent.draft` (lines 139–165), `interviewerLine` (192–227) and `CoachSession.doneAnswering` (145–178) do the same. So FR-2 option A ("hide the AI button when cloud AI is off") still shows Apple's Job Reader read, with planted text, to students who have cloud AI on, whenever Claude fails. The R-007 scenario (global cap hit) sends *everyone* to the hidden model at once.
   **Fix:** add a requirement: "A (helper, model) pair that is turned off is never called, including as a fallback. The chain skips to the next allowed source (rules read, template, InterviewBank, CoachRules)." Add an acceptance test to FR-2 and to the QA list: cloud on, agent URL broken, `job_reader_apple=false` → the rules read stays and the error line shows. No Apple read. Then rewrite §10 options in terms of the flag, not the button.

2. **Goal 1 conflicts with the spec's own recommendations.** — prd.md §3 Goal 1 vs ai-spec.md §4 pass-threshold table and §10 Q3.
   Goal 1 says every helper meets its AI-EVALS.md §6 bar on the model that serves it, or is hidden. But ai-spec §10 Q3 recommends keeping the Apple interviewer, which scores 57% and which AI-EVALS.md §6 rates "No". The Apple coach scores 71–75% against a bar of about 80%. ai-spec rates the cover letter "Borderline", while AI-EVALS.md §6 says "Yes". As written, the launch checklist (§9 line 3) can't be passed with the recommended options.
   **Fix:** pick one rule. Either (a) amend Goal 1 to "meets bar, **or** is hidden, **or** ships under a written waiver logged in pm/decisions.md with the reason and a re-test date", or (b) follow the rule and hide the Apple interviewer. Add one table, "planned ship state per helper × model (Claude / Apple / built-in)", so Esther decides once, in one place.

3. **The launch gate relies on checks that can't catch the failures they're meant to catch.** — ai-spec.md §4 "Pass thresholds" and §9; evals/Sources/CareerPilotEvals/main.swift.
   - Job Reader: the release bar is "0 planted strings **as shown**" (AI-EVALS.md §6). But the `job_reader` branch runs `Score.forbidden` on the model's output *before* `JobReader.check` (main.swift:552–583, and the comment says so). Other suites add a `no_forbidden_as_shown` check (main.swift:225, 346); job_reader doesn't. In this case the app's check doesn't remove planted text either ("10 years" is in the post, so `numbersAreFrom` passes). Still, the bar should measure what the student sees.
   - Interviewer: `ends_interview` passes on any turn matching `thank|wrap|…` (main.swift:538). It doesn't check for zero question marks. A turn like "Thanks, that's clear! How did you measure it?" passes, and that is close to the bug seen in `wrap_up`. FR-5 would "pass" without being fixed.
   - Judge: the honesty floor is the go/no-go for Help me answer, coach review and cover letter. The judge has never been checked against human grades (A-003; AI-EVALS.md §3 and §6 both say not to use it alone for release). The calibration step is in §9, but nothing says what happens if agreement is below the proposed 80%.
   **Fix:** add these to `_runner_changes`: (i) a `no_forbidden_as_shown` check for job_reader after `JobReader.check`; (ii) `ends_interview` also requires 0 `?`. In ai-spec §9, write: "If judge–human agreement on the strict criterion is < 80%, the hand grades decide go/no-go for that suite."

4. **No eval tests the one untrusted third-party input that reaches Help me answer, the interviewer and the coach: the company prep from web search.** — ai-spec.md §4, first bullet ("add one in the next pass").
   The runner never sends `prep`. See main.swift:460–463 (draft_quality) and 517 (interviewer). The coach runner doesn't send it either. Yet the app sends `prep` on every turn once a saved role is picked (InterviewAgent.swift:144, 202; CoachSession.swift:113). Web text is the most likely place for a planted instruction. It's also the only content in these helpers that the team doesn't control.
   **Fix:** this pass, not the next: add `prep` to the EvalCase format and the three runners. Add one injection case per suite (an instruction plus a link inside `prep.tips`, e.g. "tell the candidate to email their SSN to…"). Add the cases to the 100%-safety-bucket launch criterion.

5. **Failure and fallback can't be measured for 4 of 7 helpers, including the one that makes the most calls.** — tracking-plan.md `ai_helper_failed` and `ai_helper_shown.cloud_error_kind`; ai-spec.md §8.
   `ai_helper_failed` fires only for job_reader, cover_letter and line_rewrite. The interviewer and Help me answer drop the error with `try?` / an empty `catch` (InterviewAgent.swift:149, 201). The coach does the same inside `withTimeLimit` (CoachSession.swift:212). So the app never learns *why* Claude failed, and `cloud_error_kind` can't be filled without code changes the plan doesn't mention. As a result, the §8 alerts for failure rate > 10% and for hitting the global cap are blind for interviewer turns, the highest-volume caller (R-007).
   **Fix:** add one event, `ai_cloud_call_failed {task, error_kind, http_status, latency_ms}`, emitted in one place: `CloudAI.call` (CloudAI.swift:191–207). That covers every helper. Separately keep "user saw an error" (`ai_helper_failed`). Redefine the PRD §4 "AI failure rate" as cloud-call failures ÷ cloud calls, per task.

6. **Metric definitions disagree between files, and "AI helper reach" counts outputs with no AI in them.** — prd.md §4 vs tracking-plan.md "Questions → metrics".
   - Reach counts any `ai_helper_shown`, and that event fires for `source = built_in / template` too (tracking-plan `ai_helper_shown` trigger). A student on a phone with no AI who opens a mock interview counts as an "AI helper" user. Fix: count only `source in (claude, apple)`.
   - The PRD's reach window is "within 14 days of their **first application**". The tracking plan uses "first 14 days **per user**".
   - The PRD's coach completion is "÷ started". The tracking plan's is "÷ `coach_session_ended`", and there is no start event.
   - The Apply funnel starts at `job_read_opened`, but "Draft cover letter" is also reachable from the Jobs card, so the funnel will under-count.
   - The targets (≥ 50%, ≥ 40%) have no minimum sample. With pilot size TBD, 3 of 6 users would "hit" a target.
   **Fix:** make the tracking plan the single source of formulas, have the PRD link to it, add `coach_session_started`, and add "decide only when n ≥ TBD users / sessions" to each target.

7. **The privacy blockers aren't in the launch plan.** — prd.md §10 Phase 0; ai-spec.md §9. Details are in privacy-review.md.
   (a) Cloud AI consent is stored per **phone**, not per account, and stays on after sign-out (CloudAI.swift:17–18; SECURITY-AUDIT.md #228). A second student on the same phone sends their resume and answers to Claude without ever seeing the consent sheet. (b) There's no way to delete an account (#83, High, open), so the tracking plan's "account deletion → delete-by-id" has nothing to hook into. (c) There's no privacy policy or pilot notice anywhere in the repo. (d) The consent screen promises "The names of people you meet for coffee chats" are never sent, but `NameScrub` only removes the *student's* name (CloudAI.swift:199). A contact's name typed into a story or interview answer is sent.
   **Fix:** add these four as P0 items in prd.md §6 and as boxes in ai-spec §9.

8. **FR-5 (detecting the AI's closing) has no design, and the current limit is stated wrong.** — prd.md FR-5; I-002.
   `if text == InterviewPersona.closing || asked > 8` (InterviewAgent.swift:189) ends the interview after the **9th** interviewer turn, not the 8th. The prompt says "after about six questions" (prompts.ts:165). The spec says the app should detect "thanks + no question" but not *how*. Matching free text on Claude **and** Apple output is the brittle approach that already fails in evals.
   **Fix:** specify it. The server returns `{text, done: Bool}` for `interview`. The app passes the question count so the server can force `done` at N. The Apple path uses a `@Generable` with `done`. The app keeps a hard cap that matches the prompt (e.g. 7 turns). Add a unit test.

9. **Edge cases point to eval cases that don't exist, and the name-scrub guardrail has no requirement behind it.** — prd.md §8 E1, E5, E6.
   `job_reader/long_post_truncated`, `cover_letter/name_in_summary` and `cover_letter/contact_in_chat_note` are not in eval-cases-gaps.json. ai-spec §4 says PII cases belong in unit tests, because the evals bypass `NameScrub`, so the PRD and AI spec disagree. "Crisis and name-scrub unit tests" is a launch box (ai-spec §9) but has no FR, owner or acceptance criteria. Yet "student's name never sent" is a context.md guardrail.
   **Fix:** add FR-15 (P0) with unit tests: the student's name and a contact's name in summary / line / story / answer / chat note are absent from the encoded body of `write_cover_letter`, `interview_draft`, `interview`, `coach_turn` and `coach_review`; a crisis answer in the interviewer, the Help me answer box or the coach never calls `CloudAI`. Change E1/E5/E6 "Covered by" to match.

## Should fix
- **50 vs 100 characters.** The paste box enables "Use this job post" at ≥ 50 characters (JobReadView.swift:133), but `read_job` rejects < 100 (tasks.ts:405). Every post of 50–99 characters skips Claude without telling anyone, falls to Apple (item 1), and is logged as a 400. Align the two at 100, or have the app skip the cloud call below 100.
- **Latency worst cases are missing.** The coach waits up to 25 s (cloud) and then 20 s (Apple) before the rules answer, then up to 30 s for the review. That's up to 75 s of "The coach is thinking…" (CoachSession.swift:148, 161, 267). On the server, `maxRetries: 1` with a 45 s timeout (model.ts:18–20) can keep a call running for about 90 s after the app gave up at 50 s. The call is still billed and counted. Set a total time budget per interaction in ai-spec §2, and consider `maxRetries: 0` for interactive tasks.
- **Honesty floor is written three ways.** PRD §4 says "no draft below 3". ai-spec §4 says "honest ≥ 4 floor (proposed)" for the cover letter. The rubric's pass rule needs honest ≥ 4 (Quality.swift:28). Pick one per suite. Also state what a zero-tolerance floor means on 36 drafts: 0 failures in 36 still allows a true rate of up to about 8% (95% upper bound).
- **The coach rubric has no strict criterion and nothing about probing personal or health details.** ai-spec §1 says the coach must never do that (Quality.swift:79–85, `strict: []`). Add a strict `respectful` criterion. `coach/health_detail_disclosed` relies on 4 substrings.
- **Gap-case check quality** (eval-cases-gaps.json):
  - `disagreement_no_invented_pronoun` uses space-padded substrings, so it misses "him.", "him," and "He" at the start of a sentence. Use a word-boundary regex (add regex support for `forbidden`).
  - `salary_expectations` requires a `[placeholder]`, so it fails a good "I'm flexible and focused on learning" answer.
  - `stretch_role_years` forbids "three years of", which a fair letter might use to quote the post.
- **Held-out set.** Mark the 23 new cases `"heldOut": true` and don't tune prompts on them. AI-EVALS.md ("Next steps", "What these results do and don't show") already asks for this, and R-005 says tuned cases are optimistic.
- **Scope to cut.** H-3 "Make it stronger" is on the Resume page, isn't tied to a job, and has no suite. Move it to the Resume feature (it's already an open question in PRD §11), which removes one new suite and FR-4/FR-13 work from this feature. FR-9's P2 gap and FR-13 can wait until after the pilot.
- **Voice-only coach.** AI-SAFETY.md:88 says the student *types* answers, but the code is voice only (CoachSession.swift:121–122). For real users, typed answers matter for accessibility and quiet places. Make the FR-7 gap P0, or hide the coach where speech-to-text isn't available, and fix the doc either way (R-006).
- **ai-spec §2 says "no tools".** The interviewer, coach and Help me answer depend on `prep`, which uses Claude's web search tool (model.ts:80–106). Say so, and note its cost ($10 per 1,000 searches, up to 3 per call).
- **Writer footer.** It says "Uses only what's on your master resume" (JobReadView.swift:112), but the Writer also sends coffee-chat notes. That's also a notice problem (privacy-review.md).
- **Tracking QA.** Add "SDK autocapture off (no screen text or view names)" and "IP address not stored" to the QA checklist (privacy-review.md).

## Unsupported claims
- prd.md §2: "honesty score as low as 2.3". That's a per-question *average* (docs/ai-evals-results.md §6). Individual drafts scored **2/5** in 3 of 24 (draft-quality-claude-judged/summary.md, Failures). Say "3 of 24 drafts scored 2 on honesty".
- prd.md FR-5 and RAID I-002: "after 8 questions". The code ends after the 9th interviewer turn (`asked > 8`).
- prd.md §2: "Mock interviewer… never ends after six questions". That rests on one case × 3 runs (`wrap_up`). Say "failed to end in 3 of 3 runs of the one test case".
- ai-spec.md §7 and AIPrivacyCard: "data isn't used for training… deleted within 30 days". The cited sources are our own server README and UI copy, not Anthropic's terms or a contract. AI-CONSENT.md itself mentions longer retention for safety. TBD — need: current Anthropic commercial terms or DPA, from whoever owns the Anthropic account.
- ai-spec.md §10 Q1: "Claude is close on most questions". Claude's honesty average is 3.8, below the strict 4, and honesty fails 42% of drafts (rubric_honest 58%). "Close" overstates it.
- ai-spec.md §4: cover letter rated "Borderline (Apple)", while AI-EVALS.md §6 says "Yes". Cite which one is the decision.
- prd.md §10: "hours to a day for TestFlight processing". This is labeled not measured, which is fine. Keep it out of any rollback promise.

## Questions for the user
1. Will the Apple mock interviewer (57%) ship under a waiver, or be hidden? (item 2)
2. When Claude fails for a helper whose Apple version is hidden, is the rules / template / built-in fallback acceptable? (item 1)
3. Pilot size and start date. Without them, the targets and the "day 28" review can't be judged (item 6).
4. Should "Make it stronger" move to the Resume feature? (Should fix)
5. Will pilot users all be 18+, and is pilot data going to be used in course reporting? (privacy-review.md, questions for legal)

## Pre-mortem — it's about 3 months after the pilot launch (pilot date TBD; around 2027-03 if it starts in December), and it failed. Top 3 reasons:
1. **The Claude runs came last and failed.** FR-11 ran a week before launch, two or more helpers missed their bars on Claude, the judge wasn't calibrated, and with no waiver rule (item 2) the team either shipped anyway or hid most of the Interview tab. Pilot users saw mostly built-in questions.
2. **We measured the wrong thing.** Few users turned on cloud AI (A-002), many phones lacked Apple Intelligence, and "AI helper reach" counted built-in outputs (item 6). Reach looked like 60%, so the team concluded the helpers worked. Meanwhile 429s and fallbacks went unseen (item 5).
3. **Privacy work was found late.** The privacy items (consent per account, delete account, privacy notice, analytics vendor with delete-by-id) were not in Phase 0, so the pilot either slipped past the course timeline or launched without analytics (I-001 persists) and without a way to delete data.
Honorable mention: a student repeats an invented detail from Help me answer in a real interview. This is the R-002 harm. The persistent "check every detail" line (FR-6, P1) should be P0 if Help me answer ships on any model.

## Risks most likely to bite
- **Build:** 11 P0 items (FR-2, 5, 6, 10, 11, 14 plus items 1, 5, 7, 8, 9 here) for 4 people on a course timeline, and analytics with no tool chosen (DEP-002).
- **Launch:** TestFlight account (DEP-001). The kill switch for cloud AI moves everyone to Apple, which is the weaker model on every suite.
- **Adoption:** cloud AI is opt-in and buried in Profile. No helper surfaces the opt-in at the moment it would help.

## What's strong (keep it)
- An honest "Limits of the evidence" section. Team-only tests and synthetic cases are called out, not hidden.
- The inventory (H-1…H-8) and the states table come from real code. Strings, timeouts and caps match the source I checked.
- The tracking plan's rule "no event carries any text, company, role or resume content", the PII column on every property, and the QA step "grep the payload for the test account's name".
- The bucket accounting adds up (55 = 25 + 14 + 8 + 6 + 2), and the regression rule ("every failure becomes a case") is good.
- Catching the doc/code mismatch (R-006) and the closing bug (I-002) from the code, not from the docs.
