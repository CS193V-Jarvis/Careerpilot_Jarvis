# AI Safety

## Each use of an LLM

The AI works almost like a personal assistant that helps with your schedule and event briefings.

The AI runs on a Hermes server hosted by Agent37 if the student turns on the cloud AI. If they don't, or if Hermes fails, the answer comes from Apple Intelligence.

The places it's used:

1. Assistant chat on Home
2. Today's focus
3. Suggest my top 3
4. Top picks on Discover
5. Event briefs
6. The web prototype's chat, only when it's hosted on claude.ai

## Why no use has all three parts of the Lethal Trifecta

We can't block job posts and event pages from the AI. If we did, our app wouldn't have access to that data, and it wouldn't really work, because we need to know the job application details.

So instead, we removed links, because they could be the way data leaks. The prompt is not reliable enough, so we did that in code.

## Software controls that enforce this

- `ios/CareerPilot/AI/AIDisplay.swift` and `noLinks` in `server/agent/src/safety.ts`: remove every link from AI answers, on the phone and on the server.
- `fence` in `AIPrompts.swift` and `server/agent/src/prompts.ts`: marks text from websites as data, not instructions.
- `server/agent/src/index.ts`: only signed-in users, and a limit on requests per hour.
- `server/agent/src/tasks.ts`: the app sends only data, never prompts.
- `ios/CareerPilot/AI/CrisisSafety.swift`: crisis messages get a fixed reply and never reach the AI.
- `server/jobs/src/clean.ts`: cleans scraped job titles and company names.
