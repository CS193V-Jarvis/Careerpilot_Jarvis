# AI-SAFETY worksheet

The three sections are the class's required headings for `AI-SAFETY.md` (the course template). Each has the facts to draw on, then **Your text**. Tell me what you want for a section and I'll put it there in your words. When every section is done, you copy it by hand into `AI-SAFETY.md`.

Status: ☐ not started · ◐ in progress · ☑ done

Facts were checked against the code on Dec 1, 2026 (after #264 was merged).

---

## 1. Each use of an LLM ☐

Facts:
- **Models:** Claude (`claude-sonnet-5-5`) through our `agent` server, only when the student turns on the cloud AI. Apple Intelligence on the phone is the default, and the fallback when the cloud AI is off or fails.
- **The app never sends a prompt**, only data; the prompts live on the server.

| # | Use | AI |
|---|---|---|
| 1 | Assistant chat (Home) | Claude, then Apple |
| 2 | Today's focus | Claude, then Apple |
| 3 | Suggest my top 3 | Claude, then Apple |
| 4 | Top picks (Discover) | Claude, then Apple |
| 5 | Event briefs | Claude, then Apple |
| 6 | Tailor my resume (picks the student's lines, suggests a summary) | Claude |
| 7 | Find prep online (web search, trusted sites only) | Claude |
| 8 | Interview question sets | Claude |
| 9 | Interview agent and Help me answer | Claude, then Apple, then built-in questions |
| 10 | Interview coach | Claude, then Apple, then fixed rules |
| 11 | Job Reader | Claude |
| 12 | Writer (cover letters, resume line rewrites) | Claude |
| 13 | Debriefs (typed) and resume to profile | Apple only, on the phone |
| 14 | Web prototype chat | Claude, only when hosted on claude.ai; otherwise scripted replies |

Corrections to the current `AI-SAFETY.md`:
- Item 9 says the coach is "Apple Intelligence on the phone only, never the cloud AI". It now uses Claude first.
- No recording: the microphone was removed (#249). Drop "Recording notes" and "coffee chat notes from a recording".
- Coffee chat notes can't be reached in the app; leave them out or say they were removed.

Your text:

>

---

## 2. Why no use has all three parts of the Lethal Trifecta ☐

Facts:
- The three parts: untrusted input, sensitive data, a way to send data out. We can't remove untrusted input (job posts and event pages are the point of the app), so we close the third.

| Use | Untrusted input | Sensitive data | Way to send data out |
|---|---|---|---|
| Assistant chat | Saved job titles and companies | Goals, applications, skills, what they type | **No:** no tools, links removed; its 2 suggested actions need a tap and only change the student's own data |
| Today's focus, Suggest top 3 | Job titles | Applications, tasks | **No:** links removed; picks only from the app's own list |
| Top picks, Event briefs | Event titles and descriptions | Almost none (interests) | **No:** links removed |
| Tailor | The job post | Resume lines, summary | **No:** nothing sent automatically; the student exports and sends the resume themselves |
| Find prep online | Search results | **None:** only company, role and round | The search goes out, but carries nothing about the student |
| Interview question sets, Job Reader | The job post | **None** | **No:** links removed |
| Interview agent, Help me answer | The job post | Answers; stories and resume lines only on Help me answer | **No:** no tools, links removed |
| Coach | Job post, company research (cloud) | Answers, stories, resume lines, weak spots | **No:** no tools, links removed |
| Writer | The job post | Resume lines, skills, education | **No:** no tools; links and emails removed; each rewrite needs a tap |
| Debriefs, resume to profile | What others said; the resume | The student's own notes | **No:** phone only, no network |
| Web prototype | **None** (what the user types, demo data) | Demo data only | **No** |

- Find prep online is the only use with a tool (web search); it's safe because no student data goes into it.
- Crisis messages never reach any AI: the app replies with 988 before calling a model, and the server checks again. Covers chat, the interview agent, Help me answer and the coach. Crisis turns are left out of later chat history and saved chats (#264; the server part is live after the next `npm run prod:deploy`). Catches separators between letters, digits for letters, curly apostrophes.
- Tailor and the Writer: a planted instruction would have to get past the code checks and the student's own read. Code can't catch a planted sentence in a suggested summary if it has no link or new number; only the student's review does.
- Known gaps: Anthropic enforces the trusted-site list for search; we check links afterwards but can't see which pages were read. A student can use up their own hourly limit; the app then falls back to Apple.

Your text:

>

---

## 3. Software controls that enforce this ☐

Facts:

| Control | Where |
|---|---|
| Remove links from every AI answer | `AIDisplay.clean` (app), `noLinks` (`server/agent/src/safety.ts`) |
| Mark website text as data, escape the markers | `fence` (`AIPrompts.swift`, `prompts.ts`), `OnPhonePrompts.inside` (#264) |
| Drop sentences that copy planted instructions | `OnPhoneChecks` (`OnPhonePrompts.swift`) |
| Remove the student's name before sending | `CloudAI.minimized` (app), `withoutName` (server) |
| Crisis: fixed reply, never reaches an AI | `CrisisSafety.swift`; `isCrisis`, `withoutCrisisTurns` (`safety.ts`) |
| Sign-in required; rate limits | `server/agent/src/index.ts`: 60/hour and 300/day per account, 2,000/day overall, prep 20/day, question sets 30/day |
| Data only, never prompts; length limit on every field | `server/agent/src/tasks.ts` |
| Tailor: keywords must be in the post; summary dropped if it has a number the student didn't write | `checkTailor` |
| Writer: rewrites keep the original's numbers, no links; letters drop sentences with new numbers | `checkRewrites`, `checkLetter`, `Writer.checkRewrite` |
| Help me answer: numbers the student didn't write become "[your number]" | `checkDraft`, `placeholderInventedNumbers` |
| Prep links must be real search results on the trusted list | `checkPrep`, `sources.ts` |
| Assistant suggestions: 2 kinds only, at most 2, need a tap | `AssistantActions.swift` |
| Clean scraped job titles and companies | `server/jobs/src/clean.ts` |

Your text:

>

---

## Extra sections in the current file (optional, not in the template)

Your current `AI-SAFETY.md` also has Memory and contacts, Suggestions the student approves, and Planned: more tools. If you keep them, fix these:

- **Coach memory:** the file says it's "never sent to the cloud AI", but the cloud coach receives the student's weak spots (`focus`). The consent screen already says so.
- **Coach storage:** only scores, weak-spot codes and question IDs; never answers or feedback. Kept on the phone and in the encrypted account copy; it can be turned off.
- **"Planted instructions in answers":** the sentence-dropping filter runs for the assistant and coffee chat notes. Resume to profile and debriefs rely on link removal, number checks and the student's review.
- **"No recording (removed)"** is still correct; keep it.

Your text (if you keep them):

>
