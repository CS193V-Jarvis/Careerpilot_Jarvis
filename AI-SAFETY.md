# AI Safety

## Each use of an LLM

AI work almost like your personal assistant that help on your schedule and event briefing.

The AI runs on Hermes server agent 37 if the student turns on the cloud AI. If they don't or Hermes failed, the answer will come from Apple Intelligence.

The places it's used:

1. Assistant chat on Home
2. Today's focus
3. Suggest my top 3
4. Top picks on Discover
5. Event briefs
6. The web prototype's chat, only when it's hosted on claude.ai

## Why no use has all three parts of the Lethal Trifecta

We can't block job posts and event pages from the AI. Then the data would not access to our app if we do so. Then it's not really working because we need to know about the job application details.

So instead we removed link because it might be the way data leak. The prompt is not reliable enough, so we did that in code.

## Software controls that enforce this

- `ios/CareerPilot/AI/AIDisplay.swift` and `noLinks` in `server/agent/src/safety.ts`: remove every link from AI answers, on the phone and on the server.
- `fence` in `AIPrompts.swift` and `server/agent/src/prompts.ts`: marks text from websites as data, not instructions.
- `server/agent/src/index.ts`: only signed-in users, and a limit on requests per hour.
- `server/agent/src/tasks.ts`: the app sends only data, never prompts.
- `ios/CareerPilot/AI/CrisisSafety.swift`: crisis messages get a fixed reply and never reach the AI.
- `server/jobs/src/clean.ts`: cleans scraped job titles and company names.
