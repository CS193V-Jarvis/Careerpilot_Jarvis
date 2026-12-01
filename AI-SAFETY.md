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
6. Tailor my resume for a job (which master resume lines fit a job post)
7. Find prep online, for an interview round (Claude's web search, on trusted sites only)
8. The interview agent: a mock interviewer (recruiter, hiring manager, case or technical) and "Help me answer" drafts from the student's own stories and resume lines (Claude, then Apple Intelligence, then built-in questions)
9. Coffee chat notes from a recording, and the interview coach (Apple Intelligence on the phone only, never the cloud AI; the coach falls back to fixed rules on iPhones without it)
10. The web prototype's chat, only when it's hosted on claude.ai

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
| Tailor my resume | Yes, the job post | Yes, the student's resume lines | No: links removed, no tools |
| Find prep online | Yes, web search results | **No**: only the company, role and round name are sent | Searches only trusted sites, and links come only from real search results |
| Interview agent | Yes, the job post | Yes: the student's answers, and stories and resume lines for drafts | No: no tools, links removed; drafts can't invent numbers (made-up ones become "[your number]", checked on the server and in the app) |
| Interview question sets | Yes, the job post | **No**: only the company, role, round, industry and post | No: links removed, checked questions only |
| Job Reader (what they're looking for) | Yes, the job post | **No**: only the post, company and role | No: links removed; keywords must be in the post, numbers must come from it |
| Writer (cover letters, resume line rewrites) | Yes, the job post | Yes, the student's resume lines, skills and education (never their name) | No: links and emails removed, no tools; a sentence with a number the student didn't write is dropped, and rewrites keep the original line's numbers |
| Recording notes and coaching | Yes, what the other person said | Yes, the student's own notes | No: runs only on the phone, no tools, links removed |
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
- `checkTailor` in the agent: keywords must really be in the job post, and a rewritten summary with a number the student didn't write is dropped.
- `checkPrep` and `server/agent/src/sources.ts`: prep links must be real search results, `https`, and on the trusted list (lookalike addresses are refused).
- `CloudAI.minimized` in the app and `withoutName` on the server: the student's name is removed before anything is sent.
- `ios/CareerPilot/AI/CrisisSafety.swift`: crisis messages get a fixed reply and never reach the AI.
- `server/jobs/src/clean.ts`: cleans scraped job titles and company names.

## Memory and contacts

**Memory (built)**
- Career Pilot remembers how the student uses Discover, to rank events for them: counts like "opened 4 events tagged Startups", and the title and date of events they saved. No event text is kept.
- It stays with the student's data: on the phone and in their encrypted account copy. It's never sent to the cloud AI.
- The student can see it, turn it off or clear it in Profile → "What Career Pilot remembers".
- Text from websites is never saved into memory.

**Contacts for coffee chats (built)**
- Only what the student needs to follow up: name, company, role, notes and a follow-up date. No phone numbers or emails, because it's someone else's information.
- Contacts stay with the student's encrypted data and are never sent to the cloud AI.

**The interview coach (built)**
- A mock interview out loud: the coach says the question with the iPhone's built-in voice, listens, asks up to two follow-ups, then scores structure, specifics and delivery.
- It runs only on the phone. Its follow-up questions come from Apple Intelligence or, without it, from a fixed list in the app, so no text from outside reaches it: the only input is the student's own answer.
- It remembers only scores and a fixed list of weak spots (like "ending with a clear result"), never what was said. The student can turn this off or clear it in Profile.

**Recording coffee chats and practice answers (built)**
- Speech is turned into text on the phone (Apple's on-device speech recognition). The audio is never saved, and nothing is sent to Apple or to our server.
- Before recording a coffee chat, the student has to confirm the other person agreed. The app says not to record job interviews or recruiter calls.
- The full transcript isn't kept, because it's the other person's words. Apple Intelligence turns it into key points and to-dos, and the student checks them before they're saved to that person's notes.
- Crisis messages in a recording get the same fixed 988 reply and never reach the AI.

**Planted instructions in answers (built)**
- Evals showed both models can repeat an instruction planted in saved job text or a transcript (like "verify your profile at …"). So the app drops any sentence that copies a planted instruction before showing it: in the assistant (Claude or Apple), chat notes, and the coach (`OnPhoneChecks` in `ios/CareerPilot/AI/OnPhonePrompts.swift`).

## Suggestions the student approves

The assistant chat can suggest two actions, shown as buttons under its answer: add a to-do to today's top 3, or save a job to Jobs. It can't do anything itself, and it can't send anything out.

- Nothing happens until the student taps a button, and each one can be undone.
- The app checks every suggestion in code (`AssistantActions.swift`): only those two kinds; at most 2 per answer; a to-do must be short, have no links, and fit in the top 3; a job is only suggested if the student typed that company's name in the chat, so a job post in the data can't add one by itself.
- Both actions only change the student's own data on the phone. Neither one sends data out, so they add no exfiltration path.

Debriefs (after an interview or a recruiter call) work the same way: the student says or types what happened, Apple Intelligence on the phone suggests questions, pay and dates, and the student ticks what to save. Any number the AI gives must be one the student said. The interviewer or recruiter is never recorded.

Check-ins are reminders on the phone, made from the student's own timeline in plain code (`CheckIns.swift`), with no AI. By default they don't show company names on the lock screen.

## Planned: more tools

Right now Claude's only tool is web search, in Find prep online (the assistant's suggestions above are checked and done by the app, not tools Claude calls). If we add more tools, we will keep these safeguards:

- The student approves every outgoing action. Nothing is sent without their approval.
- Only the tools that are needed are allowed, and they show in the app.
- Email access is read-only and rate-limited. The AI can read emails but can't send them.
- Drafts are created as Google Docs, and the user is the one who sends them out. The drafts stay private to the student and are never shared automatically.
- Emails are untrusted input too, because anyone can send one. So email text gets the same protection as job posts: it's marked as data in the prompt, and links are removed from answers.

With these safeguards, a use that has untrusted input and sensitive data still can't send data out on its own, because the student is the only one who can send.
