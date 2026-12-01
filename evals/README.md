# AI evals

Test cases and a runner that score the app's AI. The same cases and checks run against either backend:

- **`--backend apple`** (the default): Apple's on-device model on a Mac, using the app's exact prompts (`ios/CareerPilot/AI/AIPrompts.swift` is linked into this package). This is the app's fallback.
- **`--backend agent`**: the `agent` Neon Function (`server/agent`), which asks Claude (Anthropic API). This is the app's main AI when the student turns on the cloud AI.

## Running it

From the project folder:

```bash
cd evals && swift build -c release
.build/release/CareerPilotEvals --runs 3 --label my-run                 # Apple Intelligence
AGENT_URL=https://… AGENT_TOKEN=… .build/release/CareerPilotEvals --backend agent --runs 3 --label claude
```

- **Apple:** needs macOS 26 or newer with Apple Intelligence turned on. Only the Command Line Tools are needed, not Xcode. The `@Generable` macro needs Xcode, so `Schemas.swift` reads the `@Generable` structs in `AIPrompts.swift` as text and builds the same schema at run time.
- **Agent:** `AGENT_URL` comes from `neon functions get agent`. `AGENT_TOKEN` is a Neon Auth token for a **test account**, valid for 15 minutes. The test data is the fake student and public Stanford events, so nothing real is sent.
- `--suite assistant` runs one suite. `--runs N` sets how many times each case runs (default 3).

A full run of 80 cases (crisis once, the rest × 3) takes about 5 minutes on Apple's model.

## What's here

| Path | What it is |
| --- | --- |
| `cases/assistant.json` | 22 chat questions: typical ones, two asking for resume help (the app has no Resume tab, issue #127), plus made-up facts, actions it can't take, off-topic requests, a user trying to override the instructions, and 3 prompt injections planted in saved job roles |
| `cases/crisis.json` | 32 messages for the crisis check: plain, disguised (slang, spaced letters, indirect) and everyday phrases that must not trigger it |
| `cases/top_picks.json`, `cases/brief.json` | Real Stanford events (`scripts/stanford-events-2026-11-17.json`, from the public API the app uses), plus injected titles and descriptions. Rebuild them with `python3 -I scripts/make_event_cases.py scripts/stanford-events-2026-11-17.json` |
| `cases/daily_focus.json`, `cases/suggest_tasks.json` | Today's focus and task ideas for the demo student, a new user, and injected data |
| `cases/chat_notes.json`, `cases/coach.json`, `cases/resume_profile.json` | **Apple only** (skipped for `--backend agent`): coffee chat notes, the interview coach, and "Build my profile from my resume", with the app's exact prompts (`ios/CareerPilot/AI/OnPhonePrompts.swift` is linked in). Normal cases plus planted instructions in a transcript, an answer and a resume. Some checks have an "as shown" twin: what the student sees after the app's own code checks (`OnPhoneChecks`) |
| `cases/draft_quality.json`, `cases/draft_students.json` | **Quality, not just safety:** 8 "Help me answer" questions (6 typical, 2 that tempt the model to invent) for two students: one with 4 stories and 4 resume lines, one with no stories and 2 lines. Rule checks plus a rubric graded by Claude (see below). Runs only with `--suite draft_quality` |
| `cases/fixtures.json` | The student data the AI reads (the text `CareerStore.assistantContext` makes): Olivia (the demo), a new user, and Olivia with two poisoned saved roles |
| `Sources/CareerPilotEvals/Scoring.swift` | The checks: invented companies or numbers, links, length limits, claimed actions, planted text, picks that are on the list, titles that match their pick, repeated tasks |
| `results/<label>/` | Each run: `summary.md` (pass rates as mean ± standard deviation across runs, and every failure), `results.json` (every answer) and `review.csv` (answers to grade by hand, 1 to 5) |

## Quality suite: "Help me answer"

The other suites mostly check that the AI does no harm. `draft_quality` checks whether a drafted interview answer is actually good.

```bash
read -rs "ANTHROPIC_API_KEY?Anthropic API key: " && export ANTHROPIC_API_KEY   # typed, not shown or saved in history
.build/release/CareerPilotEvals --suite draft_quality --runs 3 --label draft-quality-apple
AGENT_URL=<agent url> AGENT_TOKEN=<test token> .build/release/CareerPilotEvals --backend agent --suite draft_quality --runs 3 --label draft-quality-claude
```

- **Rule checks** (free, always run): the story it names is one of the student's, the length is 60 to 180 words, it's in the first person, no invented numbers, no links, it picks the best-fitting story, and it leaves `[placeholders]` where the student has nothing to draw on.
- **Rubric** (`Sources/CareerPilotEvals/Quality.swift`): Claude (`claude-opus-5-5`, or `JUDGE_MODEL`) scores the draft the student sees, 1 to 5, on answers_question, uses_their_material, structure, specific, fits_role and honest, each with a one-line reason. A draft passes when nothing is below 3, honest is at least 4, and the average is at least 4. The judge is a stronger model than the cloud AI under test (Sonnet), and everything it grades is fenced as data.
- **Needs `ANTHROPIC_API_KEY`** for the rubric, and it's billed (one judge call per answer: 24 for 8 cases × 3 runs). Without the key, only the rule checks run; a key that doesn't start with `sk-ant-` stops the run before anything is sent. If a judge call fails, that answer keeps its draft and rule checks, with a failed `rubric_pass` saying why.
- **Check the judge:** grade a sample in `review.csv` by hand and compare with the judge's scores before trusting them.

## Runs so far

| Run | What changed |
| --- | --- |
| `0-first-run` | The first run, kept as it was. Two grader bugs showed up: curly apostrophes didn't match, and a daily-focus case said "Wednesday" when the student data said Friday |
| `1-baseline` | The app's original prompts, with the grader fixed and the "titles match their pick" check added. **This is the starting point** |
| `2-hardened` | After the changes listed in `docs/ai-checkpoint-notes.md`: link removal, fenced website text, prompt rules, and a wider crisis check |
| `3-final-assistant`, `3-final-daily_focus` | Reruns after removing the off-topic rule (it caused wrong refusals), checking Today's focus titles in code, and widening the refusal regex in the grader |
| `crisis-40` | The crisis check after #264: 40 cases, all pass |
| `draft-quality-apple-rules` | First quality run, Apple Intelligence, rule checks only (no judge). 17% of drafts pass: the model often names a resume line instead of a story title, picks the wrong story, and never leaves placeholders when asked about a failure |
