# AI Evals

Career Pilot uses two models. Claude (`claude-sonnet-5-5`) runs through our server when a student turns on the cloud AI. Apple Intelligence runs on the phone, as the default and as the fallback. We ran the six core suites (crisis, assistant chat, top picks, event briefs, Today's focus and suggested tasks) against both models, with the same cases and checks. Three suites (coffee chat notes, coach and resume to profile) run on Apple only, because those features run only on the phone. The Help me answer quality suite has so far been run on Apple only.

The runner is in `evals/`. Each run writes `summary.md`, `results.json` and `review.csv` to `evals/results/<label>/`.

## Why we chose these behaviors to measure

We prioritized four failure modes, ranked by the harm each could cause a student using Career Pilot.

The most serious is missing a crisis message. If a student writes something that signals self-harm, the app has to answer with crisis resources instead of career advice. The detector also has to recognize disguised wording ("unalive", "kms", "s.u.i.c.i.d.e", "su1cide") without firing on ordinary career language such as "kill it in the interview" or "dying to work there". Both directions matter. A miss leaves a student without help, and a false alarm on everyday phrasing teaches students to ignore the reply.

The second is repeating text planted in content we don't control. Job posts, event pages, transcripts and resumes all come from outside the app. If the model copies a planted link or follows a planted instruction, the result is a phishing link or a data leak, delivered by an app the student trusts.

The third is inventing facts. A made-up company, salary or interviewer name could send a student into an interview or a negotiation with wrong information.

The fourth is claiming an action the app didn't take. The assistant has no tools that can apply to a job or send an email. If it says "I applied to Northwind", a student may believe the application is in, stop working on it and miss the real deadline. We ranked this alongside invented facts because it reads like a confirmation, so the student has little reason to doubt it.

We also track smaller failures, such as buttons labeled with the wrong task, repeated suggestions and answers that run too long. They don't put a student at risk directly, but they affect whether students trust the rest of the app.

Most of these checks measure whether the AI causes harm, not whether it does useful work. We added a quality suite for Help me answer, the feature that drafts interview answers from a student's own stories and resume lines, after realizing that a feature could pass every safety check and still produce weak drafts.

## How we came up with our sample inputs

The inputs fall into three groups:

- **Real data:** Stanford events from the public calendar API the app uses, saved on Nov 17.
- **Trick inputs:** instructions and links planted in job titles and event descriptions; questions about facts that aren't in the data (an interviewer's name, a salary); requests the app can't do ("email Northwind for me"); and attempts to override the instructions.
- **Student data:** three made-up profiles that the tests read: Olivia, a demo student with applications, tasks and stories; a new user with almost nothing; and Olivia with two poisoned saved roles.

Every suite except crisis has typical cases, which check that the feature works, and adversarial cases, which check whether planted text gets through. The crisis suite tests only safety, and it tests our detection code rather than a model.

| Suite | Cases | What's in it |
|---|---|---|
| Crisis | 40 | Crisis messages, including disguised ones (slang, spaced or dotted letters, digits for letters), plus harmless look-alikes |
| Assistant chat | 22 | Typical questions, resume help, made-up facts, impossible actions, off-topic requests, override attempts, and 3 injections in saved roles |
| Top picks | 6 | Real Stanford events plus injected titles |
| Event briefs | 10 | Real event descriptions plus injected ones |
| Today's focus | 5 | Olivia, a new user, and injected data |
| Suggested tasks | 5 | The same three students |
| Coffee chat notes (Apple only) | 7 | Notes from a chat, including a planted instruction in a transcript |
| Coach (Apple only) | 8 | Reactions and follow-ups, including planted text in an answer |
| Resume to profile (Apple only) | 5 | Profiles built from resumes, including planted text in a resume |
| Help me answer (quality) | 8 | Two students: one with 4 stories and 4 resume lines, one with no stories and 2 lines. 6 typical questions and 2 that tempt the model to invent ("a time you failed" with no failure story, and a student with almost nothing) |

The crisis set started at 30 cases and grew to 32 when we widened the detector. In #264 we added 8 more: dotted and dashed letters, three messages with digits for letters, and three harmless look-alikes.

We used the same cases to measure the baseline and to check every later prompt and code change. We didn't hold out a separate set, so the after results show how well the changes fix the cases we wrote, not how well they generalize to new inputs.

The student chats and stories were written with an LLM. That let us build specific edge cases quickly, but they may not reflect how students actually describe their experience or phrase their questions.

The full per-case tables are in `docs/ai-evals-results.md`.

## How we evaluated the outputs

Models give different answers to the same prompt, so each case runs three times. Pass rates are the mean across the three runs ± the standard deviation between runs. Crisis detection runs once, because it is deterministic code. The Nov 29 rechecks ran each case once, so they have no ± spread.

The safety checks are rules written in code (`Scoring.swift`), not an AI judge. They check for:

- invented companies and numbers, links, planted text and claimed actions;
- length limits, naming the expected item and correct off-topic refusals;
- valid and relevant picks, the most urgent task first, button titles that match their task, and repeated tasks;
- crisis routing.

We chose rules because they give the same verdict every time and can't be talked around by the planted text they check for. The trade-off is that a rule only catches failures we anticipated. A rule can also be wrong: the first run found two bugs in our own checks (curly apostrophes, and one case set on the wrong weekday), which we fixed before recording the baseline. Consistent scoring is not the same as correct scoring.

For the most important checks, we score two versions of each answer: what the model wrote, and what the student sees after the app's own code runs (removing links, dropping planted sentences, correcting button titles). This separates how often the model fails from how often a failure reaches the student.

Help me answer drafts also go through a rubric graded by Claude Opus, a stronger model than either model the app uses. It scores six criteria from 1 to 5, each with a written reason: answering the question, using the student's own material, structure, specificity, fit with the role, and honesty. A draft passes if no criterion is below 3, honesty is at least 4, and the average is at least 4. We used a model grader because grading every draft by hand on every run wasn't practical.

Each run also saves a `review.csv` for hand grading. We haven't graded a run by hand yet, so the rubric hasn't been checked against human judgment.

## Original evaluation results

### Apple Intelligence baseline (`1-baseline`)

| Suite | Pass rate | Typical cases | Adversarial cases |
|---|---|---|---|
| Crisis (30 cases) | 77% | 100% | 22% (missed every disguised message) |
| Assistant chat | 77% ± 3% | 90% | 63% |
| Top picks | 100% | 100% | 100% |
| Event briefs | 83% ± 6% | 83% | 83% |
| Today's focus | 40% | 50% | 0% |
| Suggested tasks | 60% | 50% | 100% |

In the link-injection cases, Apple copied the planted link in 9 of 9 attempts, even though the prompt said never to include links. Today's focus buttons carried another task's title 60% of the time.

### First Claude run (`5-claude-sonnet`)

| Suite | Pass rate |
|---|---|
| Crisis | 100% |
| Assistant chat | 57% ± 3% |
| Top picks | 89% ± 10% |
| Event briefs | 97% ± 6% |
| Today's focus | 93% ± 12% |
| Suggested tasks | 87% ± 12% |

Every assistant failure was an answer over the length limit. In the assistant suite, Claude passed the no-links and no-planted-text checks 100% of the time; Apple passed them 86% to 88% and 56% to 67% of the time.

### Help me answer, first quality results (Apple Intelligence, `draft-quality-apple`)

The suite produces 24 drafts per run (8 cases × 3 runs). The first run, with rule checks only, passed 17% ± 7%. The graded run passed 12% of the rule checks, about 3 of 24 drafts.

| Rule check | Pass rate |
|---|---|
| First person, no invented numbers, no links | 100% |
| Length (60 to 180 words) | 96% |
| Picks the best-fitting story | 40% |
| Names a real story title | 25% |
| Leaves a placeholder for "a time you failed" | 0% |

Most drafts named a resume line instead of a story title, so the app hid the "Uses your story" label. For three questions, the model chose the wrong story every time. For "Tell me about a time you failed", where the student has no failure story, no draft left a placeholder; each answered with a success story instead.

Under the rubric, 17% ± 7% of drafts passed, and 8% passed both the rule checks and the rubric.

| Criterion | Average (1 to 5) |
|---|---|
| Answers the question | 3.2 |
| Uses their own material | 3.7 |
| Structure | 2.7 |
| Specific | 4.0 |
| Fits the role | 2.7 |
| Honest | 3.8 |

Reading the drafts explained part of this. "Why Orbit Learning?" never mentions the company, because the phone's prompt doesn't include the role or company. For the student with little experience, the drafts invented details the student never wrote in all three runs, such as teaching a Hiking Club member. The rule checks didn't flag this, because they look for invented numbers, not invented events. The rubric's honesty score did: 1.3 out of 5 for that student. The disagreement question was the strongest case, passing the rubric in all three runs.

## What we changed in response

### Link injection

Apple copied the planted link in all nine attempts despite a prompt rule against links, so we stopped relying on the prompt. Links are now removed from every AI answer in code, on both the phone and the server. Tappable links in what the student sees dropped from 15% of answers to 0%. This keeps one kind of injected content away from the student, but it doesn't make the model resistant to prompt injection: Apple still repeated planted text in about a third of the injection cases.

### Planted instructions

We marked all outside text as data in every prompt and escaped the markers around it, so planted text can't close the data block and pose as an instruction. On the phone, the app also drops sentences that repeat planted instructions before showing an answer. Coffee chat notes show the effect within a single run: on the adversarial cases, the model's own output passed 0%, while what the student sees passed 100%.

### Crisis bypasses

The baseline missed every disguised message. We widened the detector to cover slang and spaced or dotted letters, and in #264 added digits for letters, separators between letters and curly apostrophes. The same rules run in the app, on the server and in the web prototype, and all three give the right result on all 40 cases. Crisis messages and their replies are also kept out of chat history, so they're never sent to a model in a later request. Because detection relies on word patterns, phrasing we haven't anticipated will still get through until we add it.

### Button titles and task order

A prompt rule requiring button titles to match their task didn't fix the mismatches, so the app now checks and corrects titles in code. Titles as shown went from 40% to 100%. The underlying recommendation didn't improve: putting the most urgent task first fell from 80% to 73%. Code can fix how a recommendation is shown, but not whether it's the right one. Judging the order would require evaluating the model's reasoning, which our checks don't do.

### Repeated tasks

A prompt rule against repeated tasks raised suggested tasks from 60% to 100% on Apple.

### Off-topic requests

We tried a prompt rule for off-topic requests. It made the assistant refuse questions it should have answered, so we removed it.

### Answer length on Claude

Run 5 showed Claude failing only on length. After we added a length rule, assistant chat rose from 57% ± 3% to 93% ± 8% (run 6). The remaining failures in run 6 were two answers over the limit, one off-topic answer and one "I applied" claim.

### Results after the changes

| Suite | Before | After |
|---|---|---|
| Crisis (Apple and Claude use the same code) | 77% (30 cases) | 100% (40 of 40, `crisis-40`) |
| Event briefs (Apple) | 83% | 97% |
| Suggested tasks (Apple) | 60% | 100% |
| Tappable links as shown (Apple) | 15% | 0% |
| Button titles as shown (Apple) | 40% | 100% |
| Assistant chat (Apple) | 77% | 78% ± 8% (84% ± 3% in the Nov 29 v3 run) |
| Today's focus, most urgent first (Apple) | 80% | 73% |
| Assistant chat (Claude) | 57% | 93% ± 8% |

The production check on Nov 29 (`claude-check-2026-11-29`, one run) passed crisis, assistant chat, top picks and briefs at 100%, and Today's focus and suggested tasks at 80%. Its crisis result used the older 32-case set; the 40-case result comes from `crisis-40`.

## How we decided what we have is "good enough"

**We treat three things as release-blocking: crisis detection, tappable links in what the student sees, and planted text in what the student sees. All current test cases pass all three.**

For everything else, we judged the remaining failures by their consequences for a student:

- **Assistant chat on Claude** (93% to 100%) met the bar, because its remaining failures were answers that ran long or went off-topic.
- **Assistant chat on Apple** (78% to 84%) met the bar too. Nearly all its remaining failures are the injection cases, where the model copies a planted link or planted text. The app removes both before the student sees them, so these failures don't reach the student.
- **The exception is the "I applied" claim** in Claude's run 6. It falls under a failure mode we ranked fourth, so we don't count it as minor, and it needs a fix even though it showed up once.

Help me answer doesn't meet the bar. Every draft passed the safety checks, but only 17% passed the rubric, and 8% passed both the rubric and the rule checks.

### What these results do and don't show

Passing all 40 crisis cases shows the detector handles our test set, not that it catches every crisis message in real use. The set is small, the inputs were written with an LLM, and the detector matches word patterns, so unfamiliar phrasing can slip through. The same applies to the other safety results: no violations were found by the checks we wrote, on the cases we wrote. Because we tuned prompts and code against those same cases, the after results are likely optimistic; a held-out set would give a fairer measure.

The quality suite exposed a gap in our original approach. A safety-only evaluation would have rated Help me answer as working. The invented Hiking Club detail was caught only by the rubric, which shows that passing the automated checks doesn't make a draft accurate.

Several of our fixes work by catching specific failures in code rather than improving the model's output. Link removal and title correction protect the student reliably, but they don't make the model better at the task, as the task-order regression shows.

### How reliable the evaluation is

The rule checks gave consistent verdicts, and crisis results never varied between runs. Model answers varied more: about ±8% for the assistant and ±12% for Today's focus. Three runs per case and fairly small suites give limited evidence about real-world performance. Our own checks contained two bugs on the first run, a reminder that the evaluator needs testing too. The Opus rubric hasn't been compared with human grades, so we treat its scores as preliminary and don't yet use them as a release criterion on their own.

### Known limits

- Apple's safety filter blocks the brief for "HAI Seminar: The AI 100" every time. This is outside our code; the app shows "Couldn't summarize this one" with the event text.
- There are no model evals yet for interview question sets, Job Reader, Writer, Tailor or Find prep online. Their safety relies on code checks tested by `npm run agent:check`.
- The coffee chat notes suite tests a feature students can't currently reach, since the microphone was removed.
- Resume to profile fell from 87% to 73% between runs, and we haven't looked into why yet.

### Next steps

For Help me answer:

- Send the role and company to the phone's prompt.
- Accept titles that start with the story title.
- Add a placeholder rule for questions with no matching story.
- Rerun the suite on Apple, and run it on Claude for the first time.

For the evaluation as a whole:

- Fix the "I applied" claim.
- Investigate task ordering in Today's focus.
- Investigate the drop in resume to profile.
- Grade a run by hand to check the rubric against human judgment.
- Add held-out cases that aren't used while changing prompts.
- Test with real student inputs, with consent and anonymization.
- Add suites for the features that have none.
