# The agent function

A Neon Function that answers the iPhone app's AI features with **Claude, through the Anthropic API**: the career assistant chat, Today's focus, Suggest my top 3, Top picks on Discover, and event briefs. The app uses it only after the student turns on **Profile → Where your AI runs → Career Pilot cloud AI**. When it's off or this function fails, the app uses Apple Intelligence on the phone instead.

## How it works

- **`POST /ai/<task>`**, signed-in users only (the app sends its Neon Auth token as `Authorization: Bearer`, like `jobs` and `userdata`). `<task>` is `assistant`, `top_picks`, `brief`, `daily_focus`, `suggest_tasks`, `tailor` (which master resume lines fit a job post) `prep` (interview prep from a web search), `interview` (a mock interviewer's next turn: recruiter, manager, case or technical; for a saved role it gets the company's reported questions from the prep search), `interview_draft` (an answer drafted from the student's own stories and resume lines; `checkDraft` turns numbers they didn't write into "[your number]"), `read_job` (the Job Reader: what a post is looking for, from the post only), `write_cover_letter` and `rewrite_lines` (the Writer: from the student's own resume facts, never their name), or `interview_questions` (practice questions for one job's role, industry and round, from only the company, role, round, industry and job post: nothing about the student; checked by `checkQuestions`, 30 a day per account). The body is that task's **data only**, never a prompt. The shapes are in `src/tasks.ts`, and the app side is `ios/CareerPilot/AI/CloudAI.swift`.
- **The prompts live here**, in `src/prompts.ts`. They started as copies of the app's on-device prompts (`ios/CareerPilot/AI/AIPrompts.swift`), plus rules for text from websites and a description of the JSON to return.
- **Claude is called** with the official Anthropic SDK (`src/model.ts`): model `claude-sonnet-5-5` by default, effort `medium`, not streamed, 45-second timeout. If Anthropic's safety classifiers decline a request, that's an error and the app uses Apple Intelligence instead (no fallback model).
- **The answer is checked** before it goes back: the JSON has to have the right fields, pick numbers have to be on the list (once each), lists are cut to their limits, and every string goes through `noLinks`.
- **`GET /`** says whether the cloud AI is set up (`{"ai": true}`), for checking it's working.

## Setting it up

1. **Get an Anthropic API key** at console.anthropic.com (Settings → API keys). Use a separate key for each tier, and set a monthly spend limit on the account.

2. **Set the key on each tier.**
   - **Development:** add it to `.env.development` (gitignored), then run `npm run dev:deploy`:
     ```
     ANTHROPIC_API_KEY=<your development key>
     ```
     Optional: `CLAUDE_MODEL` (default `claude-sonnet-5-5`) and `CLAUDE_EFFORT` (`low`, `medium` or `high`; default `medium`, lower is faster and cheaper).
   - **Production:** set it **on Neon only**, never in a file on a laptop. In the project folder, type the key at a hidden prompt (so it isn't saved in your shell history), then deploy just the agent with it:
     ```
     read -rs ANTHROPIC_API_KEY && neon functions deploy agent --branch production --src server/agent/src/index.ts \
       --env ANTHROPIC_API_KEY="$ANTHROPIC_API_KEY"
     unset ANTHROPIC_API_KEY
     ```
     Later `npm run prod:deploy` runs keep it: `neon.ts` marks these settings `onUndefined: "skip"`, so a deploy without them doesn't remove them. Keep a copy of the key in the team's password manager.

3. **Check:** `curl <agent address>/` should say `{"ai":true}`. The app's addresses for both tiers are in `ios/CareerPilot/Shared/AppEnvironment.swift`.

## Safety

The Lethal Trifecta is untrusted input, sensitive data and a way to send data out. This function's model gets the first two, so the third is closed off:

| Leg | What's true here | What enforces it |
| --- | --- | --- |
| Untrusted input | Yes: job titles and companies come from careers pages, and event text comes from Stanford's calendar | `server/jobs/src/clean.ts` cleans job text when it's collected. Here, `line`/`plain` strip hidden characters and cap lengths, and `fence` marks website text as data |
| Sensitive data | Yes: the student's goal, applications, skills and tasks | Only the signed-in student's own data, sent by their own app. The name is removed on the phone (`CloudAI.minimized`) and again here (`withoutName`). Claude keeps nothing between requests: each call is independent |
| Sending data out | **No** | Claude is given no tools in this function except web search in `prep` (below), so it can only write text. Answers go only to the student who asked, and `noLinks` here plus `AIDisplay.clean` in the app turn every link into plain text, so nothing can be sent to an outside address by a tap |

Also:

- **Crisis messages** get the fixed reply with 988 and never reach Claude (`isCrisis`, the same words as `CrisisSafety.swift` in the app).
- **Rate limits and cost cap.** Each account can make `AGENT_HOURLY_LIMIT` requests per hour (default 60), counted in the `agent_usage` table (account id, hour and count only), and 300 a day. Everyone together can make 2,000 a day, a ceiling on the provider bill. These two use `server/shared/rateLimit.ts`. Over any limit the answer is 429 and the app uses Apple Intelligence.
- **Nothing is stored by us.** Questions and answers aren't saved. Under Anthropic's API terms, API data isn't used to train models by default and is deleted within 30 days. The API's error text is logged on the server, but it isn't sent to the app.
- **Requests over 64 KB are refused**, and each field has its own length limit (`max` in `src/tasks.ts`).

### Interview prep (`prep`) and web search

`prep` is the only task where Claude has a tool: Claude's own web search (`web_search_20260209`).
- **No student data goes in.** The request is only the company, role and round name, so a search query can't carry anything private. Without the sensitive-data leg, the trifecta can't form in this call.
- **Only trusted sites.** `allowed_domains` (from `src/sources.ts`) makes Anthropic's servers return results only from those sites, at most 3 searches per request.
- **Links are checked here, never taken from Claude's text.** Each tip names a search result. `checkPrep` keeps only results that really came back, are `https`, and are on the list (subdomains are fine, lookalikes like `glassdoor.com.evil.io` aren't). Each one is labeled ("Career guide", "Interview reports from candidates"…). Claude's own text still goes through `noLinks`.
- **Cost:** web search is $10 per 1,000 searches plus tokens, so `prep` has its own cap of 20 a day per account.

`tailor` checks its answer too: keywords must be whole words in the job post, and a rewritten summary with a number the student didn't write is dropped (`checkTailor`).

## Commands (from the project folder)

| Command | What it does |
| --- | --- |
| `npm run prod:deploy` / `npm run dev:deploy` | Deploys production / the development tier. Production also deploys itself when server code merges into main (`.github/workflows/deploy-server.yml`) |
| `npm run agent:check` | Checks the TypeScript for mistakes |
| `npm run agent:test` | Checks the answer checks (`checkTailor`, `checkPrep`, the site list) with made-up good and bad answers. No model, no network |
| `neon functions get agent` | Prints the function's URL |
| `neon logs query --source function --since 1h` | Shows recent requests and errors |
| `AGENT_URL=… AGENT_TOKEN=… swift run -c release --package-path evals CareerPilotEvals --backend agent` | Runs the AI evals against this function (see `evals/README.md`) |
