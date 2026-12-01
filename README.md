# Career Pilot

A voice-driven **career accountability agent** for iPhone. You tell it where you want your career to go. It books the work on your calendar, helps you start, checks whether you did it, and changes the plan when you don't.

> Formerly codenamed "Jarvis". The prototype file keeps its old name, `jarvis-prototype.html`, so links and open branches don't break. The version before the Career Pilot redesign is saved as the git tag `v1-before-homepage-redesign`.

This repo holds the **product spec**, a **clickable web prototype**, the **native iPhone app** (SwiftUI, in [`ios/`](ios/)), and its **backend**: Neon Functions in [`server/`](server/) for open roles (`jobs`), saving (`userdata`) and the AI (`agent`, which asks **Claude** through the Anthropic API). The iPhone app's AI uses Claude when you turn it on, and Apple Intelligence on the phone otherwise.

| File | What it is |
| --- | --- |
| [`product-spec.md`](product-spec.md) | The product spec (v0.3): problem, research, the Commit → Schedule → Show up → Check → Adjust loop, the 6 focus areas and 23 modes, requirements (FR-1 to FR-34), architecture, safety, risks and milestones |
| [`jarvis-prototype.html`](jarvis-prototype.html) | The prototype: one self-contained HTML file with an iPhone-sized UI, demo data for one week, and an optional live AI chat |
| [`TECHNICAL.md`](TECHNICAL.md) | How the prototype works inside, and how to add to it without breaking other people's work |
| [`ios/`](ios/) | The native iPhone app: an Xcode project with all five tabs and saving. See [`ios/README.md`](ios/README.md) for full setup steps |
| [`server/`](server/) | The Neon Functions: `jobs` (open roles), `userdata` (saving) and `agent` (the AI, through Claude; see [`server/agent/README.md`](server/agent/README.md)) |
| [`evals/`](evals/) | The AI evals: test cases, scoring and results, for Apple Intelligence and for the `agent` function ([`evals/README.md`](evals/README.md)) |
| [`AI-EVALS.md`](AI-EVALS.md), [`AI-SAFETY.md`](AI-SAFETY.md), [`AI-CONSENT.md`](AI-CONSENT.md) | Checkpoint 2 write-ups (written by hand). Technical facts for them: [`docs/ai-checkpoint-notes.md`](docs/ai-checkpoint-notes.md) |

## Run the prototype

There is no build step and nothing to install.

- **Quickest:** open `jarvis-prototype.html` in any modern browser (double-click it).
- **From a local server**, for example if your browser limits files opened from disk:

  ```sh
  python3 -m http.server 8000 --bind 127.0.0.1
  ```

  Then open <http://localhost:8000/jarvis-prototype.html>.

On a wide screen it's a web app with a sidebar on the left (Dashboard, Career Profile, Resume & Cover Letters, Interview Prep, Job Tracker). At phone width the sidebar becomes a tab bar along the bottom. Everything you do is saved in your browser, so a reload picks up where you left off. **Reset the demo**, at the bottom of the sidebar, starts over.

The Talk tab uses scripted replies, so it works offline. It switches to a live model only when the file is hosted as a claude.ai Artifact (see [TECHNICAL.md](TECHNICAL.md#talk-the-agent-chat)).

## Run the iPhone app

The native app runs on your own iPhone for free with a normal Apple ID; no paid Apple Developer account is needed. You need a **Mac**, **Xcode 16 or newer** (free in the Mac App Store), an **iPhone** and a cable that carries data. Full steps and troubleshooting are in [`ios/README.md`](ios/README.md).

1. **Get the latest code on `main`:** `git checkout main`, `git pull`. Then open `ios/CareerPilot.xcodeproj` in Xcode.
2. **Sign in to Xcode once:** Xcode → Settings → Accounts → **+** → Apple ID.
3. **Set up signing once:** click the blue **CareerPilot** icon in the sidebar → under **TARGETS** pick **CareerPilot** → **Signing & Capabilities**. Set **Team** to *your name (Personal Team)*, then change **Bundle Identifier** to end in your initials, for example `edu.cs193v.CareerPilot-ab`. **Everyone has to change it**: the one in the project belongs to the teammate who created it, and each identifier can belong to only one Apple ID.
4. **Simulator:** pick an iPhone simulator at the top of the window and press **▶**.
5. **Your iPhone:** plug it in and tap **Trust**. Choose your phone in Xcode and press **▶**. The first try fails; that's expected. Then on the phone go to **Settings → Privacy & Security**, scroll to the bottom, and turn on **Developer Mode**; it only appears after that first try. Restart, then press **▶** again.
6. If the phone says **"Untrusted Developer"**: **Settings → General → VPN & Device Management** → your Apple ID → **Trust**.

Good to know:

- **The free version expires after 7 days.** Plug the phone in and press **▶** again.
- **Keep your signing changes out of commits.** Your Team and Bundle Identifier are saved in `ios/CareerPilot.xcodeproj/project.pbxproj`. If everyone commits their own, every pull ends in a merge conflict. In GitHub Desktop, uncheck that file before committing; in the terminal, `git add` only the files you changed on purpose.
- **Your data stays on your phone.** Changes are saved after every tap; **Reset the demo**, at the bottom of the Dashboard, starts over.

## What to try

The demo follows Olivia, a junior looking for a PM internship, on a Tuesday in week 3. **Demo tour**, at the bottom of the sidebar, lists these steps too. The app has five tabs:

1. **Dashboard:** "Good morning, Olivia", the AI career assistant box, and three cards (active applications, upcoming interviews, career goals in progress). Below them: the next block today, what needs your attention and today's top 3. Ask the assistant a question, start the 9:00 application block and draft the Northwind follow-up.
2. **Profile:** target roles, industries, locations, skills (tap the dots to change a level), strengths and what Olivia wants next.
3. **Resume:** make a weak line stronger, tailor for a role to see missing keywords, and draft cover letters.
4. **Interview:** the upcoming Orbit Learning interview and its prep brief, practice questions you rate yourself on, and a story bank.
5. **Jobs:** the application tracker. Filter by stage, tap a role to move it, add a role.
6. **Ask Career Pilot** (the assistant box on the Dashboard, or the bar at the bottom of the other pages): "How's my job search going?" or "I'm stuck on my cover letter."
7. **Theme** (top right): pick Light, Dark, Sage, Sand, Ocean or Plum, or match your phone.

The earlier life modules (Health, Money, Mind & Meaning, Friends, Family & Community, Partner) and the Plan, Areas, People and Review tabs are still in the file but no longer in the navigation.

## Status

| Tab | Prototype screen | iPhone app |
| --- | --- | --- |
| Dashboard | ✅ | ✅ |
| Career profile | ✅ | ✅ |
| Resume & cover letters | ✅ | ✅ |
| Interview prep | ✅ | ✅ |
| Job tracker | ✅ | ✅ |
| AI chat | ✅ (scripted, or live as an Artifact) | ✅ Claude (opt-in) or Apple Intelligence |
| Saving | ✅ (in the browser) | ✅ (on the phone) |

The next milestones are in the spec under *Milestones*. Claude now answers the app's AI features through the `agent` function. Memory, scheduled check-ins and tools are planned, built on our own backend.

## Working on this repo

- Branch from `main` as `feature/<area>` or `fix/<thing>`, then open a pull request. Mention the issue it closes (`Resolves #N`).
- The whole prototype is **one file**, so merges conflict easily. Read [Merging the prototype](TECHNICAL.md#merging-the-prototype) before you merge `main` into your branch. A bad merge silently deleted the Mind & Meaning module once (#7).
- Check your change in both light and dark mode and at phone width before you open the PR.

## Tiers and secrets

| Tier | What it is | App | Secrets |
| --- | --- | --- | --- |
| **Development** | Neon project `jarvis-development`: its own database, sign-in and functions, no real users | Run with `-useDevelopment YES` (Xcode → Edit Scheme → Arguments) | Its database password is in your gitignored `.env.development` |
| **Production** | Neon project `spring-thunder-94368150`: the real app | Default | **None on laptops.** `npm run prod:deploy` signs in with your Neon account; Neon gives the functions their database connection; production's Anthropic API key is set on Neon |

- `.env.example` lists the variable names. Never commit a `.env` file; the gitleaks rules block it.
- **Coding agents can't read secrets or touch Neon:** `.claude/settings.json` blocks reading `.env` files, running `neon`, `psql` and the deploy and check scripts, and the Neon tools. People run deploys; the agent writes and tests code.
- Keep backup copies of secrets in the team's password manager, not in the project folder.

## Run your own copy of the backend

1. Make a [Neon](https://neon.com) account, install the CLI (`npm i -g neon`), and sign in with `neon login`.
2. Create a project in `aws-us-east-2` and link this folder to it: `neon link`.
3. `cp .env.example .env.development`, set `JARVIS_TIER=development`, then deploy: `npm run dev:deploy`. This turns on Neon Auth, deploys `jobs`, `userdata`, `agent` and `authreturn`, and fills in the rest of `.env.development`.
4. Fill the job tables once (later the schedule does it): `npm run jobs:refresh -- 25 fast`.
5. Point the app at it: put your function and Neon Auth addresses in `ios/CareerPilot/Shared/AppEnvironment.swift`. They aren't secrets; `neon functions list` prints them.
6. For "Continue with Google" (not shown in the app for now, #236), trust the return function: `neon neon-auth domain add https://<branch-id>-authreturn.compute.<region>.neon.tech`.
7. Optional: Claude cloud AI. See [`server/agent/README.md`](server/agent/README.md).

## Running the tests

| Command | What it tests |
| --- | --- |
| `npm test` | The web prototype in a browser (Playwright), below |
| `npm run app:check` | The iPhone app's plain-Swift logic: the resume reader on 8 sample resumes, merging, and password checks (110 checks, runs on Mac or Linux) |
| `npm run backend:check` | The development backend: sign-in, tokens, email codes, Google's return path, per-user encryption, privacy between accounts, rate limits |
| `npm run backend:check:prod` | Production, read-only, demo account only. Add `PROD_READONLY_DATABASE_URL` (the read-only login, from the password manager) for the database checks |
| `npm run jobs:check`, `userdata:check`, `agent:check`, `authreturn:check` | Type checks for each Neon Function |
| `evals/` | Apple Intelligence evals; see [`evals/README.md`](evals/README.md) and `AI-EVALS.md` |

Browser tests live in `tests/` and use [Playwright](https://playwright.dev). They open `jarvis-prototype.html` with fresh demo data at desktop (1280px) and phone (390px) width, click through every career screen, and fail if the page shows a JavaScript error.

```sh
npm install      # once, installs @playwright/test
npm test         # runs all tests
npx playwright test tests/jobs.spec.js   # one file
```

| File | Covers |
| --- | --- |
| `navigation.spec.js` | The five tabs, sidebar vs. bottom bar, no sideways scrolling |
| `dashboard.spec.js` | Greeting, stat cards, AI assistant, needs-your-attention, top 3, focus sessions |
| `profile.spec.js` | Goals, skill levels, adding skills, editing the profile, HTML escaping |
| `resume.spec.js` | Strengthening lines, keyword tailoring, cover letters |
| `interview.spec.js` | Upcoming interviews, practice ratings, story bank, prep briefs |
| `jobs.spec.js` | Stage filters, adding, moving and removing roles |
| `chat.spec.js` | Scripted chat replies, suggestion chips, the crisis safety reply |
| `app.spec.js` | Saving, Reset the demo, older saved data, sheets, tour, color themes |

GitHub also runs `npm run lint` and `npm test` on every push and pull request (`.github/workflows/checks.yml`). The result shows as the **lint and tests** check on the PR. Running them yourself first is optional, but it catches problems before you push.

## Secret scanning

[gitleaks](https://github.com/gitleaks/gitleaks) checks for API keys, tokens and passwords in two places:

- **On every push and pull request:** the `gitleaks` GitHub Action scans the full history and fails if it finds a secret.
- **Before each commit and each push, on your machine:** the pre-commit hook scans what you're committing, and the pre-push hook scans the commits you're about to send to GitHub, which catches anything committed with `--no-verify`. Install gitleaks (`brew install gitleaks` on macOS), then turn on both hooks once per clone:

  ```sh
  git config core.hooksPath .githooks
  ```

The rules are in `.gitleaks.toml`: gitleaks' built-in rules, plus database connection strings with a password, Neon API keys, any `.env` file except `.env.example`, and Apple `.p8` key files. If it flags something that isn't a secret, add the fingerprint it prints to `.gitleaksignore`. Test the hooks with made-up secrets only.

## Security

See [SECURITY-AUDIT.md](SECURITY-AUDIT.md) for the latest security audit: what was checked, what's done well, and the open findings (GitHub issues with the `security` label).
