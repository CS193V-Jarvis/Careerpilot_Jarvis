# The agent function

A Neon Function that answers the iPhone app's AI features with the team's **Hermes Agent**: the career assistant chat, Today's focus, Suggest my top 3, Top picks on Discover, and event briefs. The app uses it only after the student turns on **Profile → Where your AI runs → Career Pilot cloud AI**. When it's off or this function fails, the app uses Apple Intelligence on the phone instead.

## How it works

- **`POST /ai/<task>`**, signed-in users only (the app sends its Neon Auth token as `Authorization: Bearer`, like `jobs` and `userdata`). `<task>` is `assistant`, `top_picks`, `brief`, `daily_focus` or `suggest_tasks`. The body is that task's **data only**, never a prompt. The shapes are in `src/tasks.ts`, and the app side is `ios/CareerPilot/AI/HermesAgent.swift`.
- **The prompts live here**, in `src/prompts.ts`. They started as copies of the app's on-device prompts (`ios/CareerPilot/AI/AIPrompts.swift`), plus rules for text from websites and a description of the JSON to return.
- **Hermes is called** through its OpenAI-compatible API server: `POST {HERMES_URL}/v1/chat/completions`, not streamed, with a 45-second timeout (`src/hermes.ts`).
- **The answer is checked** before it goes back: the JSON has to have the right fields, pick numbers have to be on the list (once each), lists are cut to their limits, and every string goes through `noLinks`.
- **`GET /`** says whether Hermes is set up (`{"hermes": true}`), for checking it's working.

## Setting it up

1. **On the team's Hermes instance (Agent37):** turn on the API server and set its key:

   ```
   API_SERVER_ENABLED=true
   API_SERVER_KEY=<a long random secret>
   API_SERVER_HOST=0.0.0.0
   ```

   Restart it with `hermes gateway`. Find the public HTTPS address Agent37 gives the API (port 8642 by default). On Agent37 it looks like `https://<id>-8642.agent37.app`; `-9119` is the web chat page, not the API. Agent37's gateway checks your account key (`sk_live_…`) in an `X-Agent37-Key` header, then Hermes checks `API_SERVER_KEY`, so set both below.

2. **Turn off Hermes's tools and memory for this instance.** This function can't control them from outside, so the instance itself has to be set up this way. Use an instance only for Career Pilot, with no web browsing, no terminal or code tools, no MCP servers, no messaging or email, no scheduled jobs, and no long-term memory. See the Hermes docs for the exact settings in your version. **This is part of the safety design (`AI-SAFETY.md`). Don't point this function at a personal Hermes that has tools or memory.**

3. **Here:** add these to `.env.local` (never commit it):

   ```
   HERMES_URL=https://<your-instance-api-address>
   HERMES_API_KEY=<the API_SERVER_KEY from step 1>
   AGENT37_KEY=<your Agent37 sk_live_ key, if the address is an agent37.app gateway>
   HERMES_MODEL=hermes-agent
   AGENT_HOURLY_LIMIT=60
   ```

4. **Deploy:** `npm run prod:deploy` (production, reads `.env.local`). For the development tier, put a **separate** key in `.env.development` and run `npm run dev:deploy`. `neon.ts` declares these settings, so each tier uploads its own. The app's addresses for both tiers are in `ios/CareerPilot/Shared/AppEnvironment.swift`.

## Safety

The Lethal Trifecta is untrusted input, sensitive data and a way to send data out. This function's model gets the first two, so the third is closed off:

| Leg | What's true here | What enforces it |
| --- | --- | --- |
| Untrusted input | Yes: job titles and companies come from careers pages, and event text comes from Stanford's calendar | `server/jobs/src/clean.ts` cleans job text when it's collected. Here, `line`/`plain` strip hidden characters and cap lengths, and `fence` marks website text as data |
| Sensitive data | Yes: the student's goal, applications, skills and tasks | Only the signed-in student's own data, sent by their own app. The name is removed on the phone (`HermesAgent.minimized`) and again here (`withoutName`). Hermes keeps no memory (setup step 2) |
| Sending data out | **No** | No tools on the Hermes instance (setup step 2). Answers go only to the student who asked, and `noLinks` here plus `AIDisplay.clean` in the app turn every link into plain text, so nothing can be sent to an outside address by a tap |

Also:

- **Crisis messages** get the fixed reply with 988 and never reach Hermes (`isCrisis`, the same words as `CrisisSafety.swift` in the app).
- **Rate limits and cost cap.** Each account can make `AGENT_HOURLY_LIMIT` requests per hour (default 60), counted in the `agent_usage` table (account id, hour and count only), and 300 a day. Everyone together can make 2,000 a day, a ceiling on the provider bill. These two use `server/shared/rateLimit.ts`. Over any limit the answer is 429 and the app uses Apple Intelligence.
- **Nothing is stored.** Questions and answers aren't saved. Hermes's error text is logged on the server, but it isn't sent to the app.
- **Requests over 64 KB are refused**, and each field has its own length limit (`max` in `src/tasks.ts`).

## Commands (from the project folder)

| Command | What it does |
| --- | --- |
| `npm run prod:deploy` / `npm run dev:deploy` | Deploys production / the development tier |
| `npm run agent:check` | Checks the TypeScript for mistakes |
| `neon functions get agent` | Prints the function's URL |
| `neon logs query --source function --since 1h` | Shows recent requests and errors |
| `AGENT_URL=… AGENT_TOKEN=… swift run -c release --package-path evals CareerPilotEvals --backend agent` | Runs the AI evals against this function (see `evals/README.md`) |
