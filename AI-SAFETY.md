# AI Safety

## Each use of an LLM

The AI works almost like a personal assistant that helps with the student's schedule and event briefings.

The AI runs on a Hermes server hosted by Agent37 if the student turns on the cloud AI. Hermes uses AI models from Nous Portal, OpenAI and Anthropic (Claude). If they don't, or if Hermes fails, the answer comes from Apple Intelligence.

The places it's used:

1. Assistant chat on Home
2. Today's focus
3. Suggest my top 3
4. Top picks on Discover
5. Event briefs
6. The web prototype's chat, only when it's hosted on claude.ai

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
| Web prototype chat | No, only what the user types and demo data | Demo data only | No: shown as plain text, no links |

Top picks and event briefs have almost no sensitive data, and the web prototype has no untrusted input, so those uses are missing two parts of the trifecta, not just one.

Crisis messages never reach any AI: the app replies with crisis help (988) itself, before calling the model.

**Known gap:** this only works if our Hermes instance on Agent37 has no tools (no web browsing, email or messaging) and no memory shared between users. That's a setting on Agent37, and our code can't check it, so the team has to set it up correctly. This is true whichever model Hermes uses: Nous Portal, OpenAI or Claude.

## Software controls that enforce this

- `ios/CareerPilot/AI/AIDisplay.swift` and `noLinks` in `server/agent/src/safety.ts`: remove every link from AI answers, on the phone and on the server.
- `fence` in `AIPrompts.swift` and `server/agent/src/prompts.ts`: marks text from websites as data, not instructions.
- `server/agent/src/index.ts`: only signed-in users, and a limit on requests per hour.
- `server/agent/src/tasks.ts`: the app sends only data, never prompts.
- `ios/CareerPilot/AI/CrisisSafety.swift`: crisis messages get a fixed reply and never reach the AI.
- `server/jobs/src/clean.ts`: cleans scraped job titles and company names.

## Planned: memory and tools

Right now Hermes has no memory and no tools. We plan to add both, with these safeguards:

**Memory**
- Each user has separate memory. We're going to host it on Agent37, so one user's memory can never show up in another user's answers.
- Users should be able to see and delete what's remembered. We're going to build a dashboard around that.
- Text from websites and emails is never saved into memory, only what the student said or confirmed.

**Tools**
- The student approves every outgoing action. Nothing is sent without their approval.
- Only the tools that are needed are allowed, and they show on the dashboard.
- Email access is read-only and rate-limited. The AI can read emails but can't send them.
- Drafts are created as Google Docs, and the user is the one who sends them out. The drafts stay private to the student and are never shared automatically.
- Emails are untrusted input too, because anyone can send one. So email text gets the same protection as job posts: it's marked as data in the prompt, and links are removed from answers.

With these safeguards, a use that has untrusted input and sensitive data still can't send data out on its own, because the student is the only one who can send.

