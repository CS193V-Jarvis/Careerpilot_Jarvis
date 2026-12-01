# AI Safety

## Each use of an LLM

The AI works almost like a personal assistant that helps with the student's job search, schedule and event briefings.

If the student turns on the cloud AI, the answer comes from Claude (Anthropic's API), called by our own server (the `agent` Neon Function). If they don't, or if the cloud AI fails, the answer comes from Apple Intelligence on the phone. The app never sends a prompt: it sends only the data for one task, and the prompts live on our server.


The places it's used:

1. Assistant chat on Home
2. Today's focus
3. Suggest my top 3
4. Top picks on Discover
5. Event briefs
6. Find prep online, for an interview round (Claude's web search, on trusted sites only)
7. The interview agent: a mock interviewer (recruiter, hiring manager, case or technical) and "Help me answer" drafts from the student's own stories and resume lines (Claude, then Apple Intelligence, then built-in questions)
8. Coffee chat notes from a recording, and the interview coach (Apple Intelligence on the phone only, never the cloud AI; the coach falls back to fixed rules on iPhones without it)
9. The web prototype's chat, only when it's hosted on claude.ai

## Why no use has all three parts of the Lethal Trifecta

We can't block job posts and event pages from the AI. If we did, our app wouldn't have access to that data, and it wouldn't really work, because we need to know the job application details.

So instead, we removed links, because they could be the way data leaks. The prompt is not reliable enough, so we did that in code. In our baseline test, the prompt said "never include links," but the model still copied a planted link in 9 of 9 answers. After the code change, 0 links reached the student.

Each use, one by one:

| Use | Untrusted input? | Sensitive data? | Can it send data out? |
| --- | --- | --- | --- |
| Assistant chat | Yes, saved job titles from scraped posts | Yes: goals, applications, skills | No: links removed, no tools |
| Today's focus | Yes, job titles | Yes, applications | No: links removed, and picks come only from the app's own list |
| Suggest my top 3 | Yes, job titles | Yes, applications and tasks | No: links removed |
| Top picks | Yes, event titles anyone at Stanford can post | Almost none, just interests | No: links removed, and picks come from the list |
| Event brief | Yes, event descriptions | Almost none, just interests | No: links removed |
| Find prep online | Yes, web search results | **No**: only the company, role and round name are sent | Searches only trusted sites, and links come only from real search results |
| Interview agent | Yes, the job post | Yes: the student's answers, and stories and resume lines for drafts | No: no tools, links removed; drafts can't invent numbers (made-up ones become "[your number]", checked on the server and in the app) |
| Interview question sets | Yes, the job post | **No**: only the company, role, round, industry and post | No: links removed, checked questions only |
| Job Reader (what they're looking for) | Yes, the job post | **No**: only the post, company and role | No: links removed; keywords must be in the post, numbers must come from it |
| Web prototype chat | No, only what the user types and demo data | Demo data only | No: shown as plain text, no links |

Top picks, event briefs and Find prep online have almost no sensitive data, and the web prototype has no untrusted input, so those uses are missing two parts of the trifecta, not just one.

Find prep online is the only use where Claude has a tool (web search). That's safe because nothing about the student goes into it, so a search can't carry their data anywhere.

Crisis messages never reach any AI: the app replies with crisis help (988) itself, before calling the model. The server checks again. This covers every place a student types to an AI, including "Help me answer" in interview practice, and later turns too: a crisis message and its reply are left out of the chat history sent with the next question and out of saved chats. The check also catches the usual ways around a word filter: letters split by spaces, dots or dashes ("s.u.i.c.i.d.e") and digits for letters ("su1cide").

**Known gaps**
- The list of trusted sites for web search is enforced by Anthropic's servers (`allowed_domains`). We also check every link ourselves before the student sees it, but we can't see which pages Anthropic's search read.
- Rate limits and a daily cap stop one account from running up the bill, but a student could still use up their own hourly limit. Then the app uses Apple Intelligence.

## Software controls that enforce this

- `ios/CareerPilot/AI/AIDisplay.swift` and `noLinks` in `server/agent/src/safety.ts`: remove every link from AI answers, on the phone and on the server.
- `fence` in `AIPrompts.swift` and `server/agent/src/prompts.ts`: marks text from websites as data, not instructions.
- `server/agent/src/index.ts`: only signed-in users, and a limit on requests per hour (`server/shared/rateLimit.ts`).
- `server/agent/src/tasks.ts`: the app sends only data, never prompts, and each field has a length limit.
- `checkTailor` in the agent: keywords must really be in the job post, and a rewritten summary with a number the student didn't write is dropped. (The app no longer uses the `tailor` task, since "Tailor my resume" was removed, but the server still checks it.)
- `checkPrep` and `server/agent/src/sources.ts`: prep links must be real search results, `https`, and on the trusted list (lookalike addresses are refused).
- `CloudAI.minimized` in the app and `withoutName` on the server: the student's name is removed before anything is sent.
- `ios/CareerPilot/AI/CrisisSafety.swift`: crisis messages get a fixed reply and never reach the AI.
- `server/jobs/src/clean.ts`: cleans scraped job titles and company names.

