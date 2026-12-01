# Career Pilot

An iPhone app for career assistance all in one place: profile and resume, open roles that fit, applications, interview practice, coffee chats and campus career events. Its AI assistant uses **Claude** (through our server) when the student turns the cloud AI on, and **Apple Intelligence** on the phone otherwise.

| Folder | What it is |
| --- | --- |
| [`ios/`](ios/) | The iPhone app (SwiftUI, iOS 17+). More help: [`ios/README.md`](ios/README.md) |
| [`server/`](server/) | Neon Functions: `jobs` (open roles), `userdata` (encrypted account copy), `agent` (cloud AI) and `authreturn` (sign-in return page) |
| [`evals/`](evals/) | AI evals: cases, scoring and results |
| [`user-testing/`](user-testing/) | User test notes, one file per feature |
| `jarvis-prototype.html` | The early web prototype ("Jarvis" was the codename) |

The checkpoint write-ups are `SECRETS.md`, `ENCRYPTION.md`, `COST-CONTROLS.md`, `SECURITY-AUDIT.md`, `AI-EVALS.md`, `AI-SAFETY.md` and `AI-CONSENT.md`.

## Run the app

**Use a real iPhone.** The simulator runs the app, but the resume step in onboarding, which builds your profile from your resume, mostly doesn't work there:
- **Scan a paper resume** needs a camera, so it doesn't appear.
- The simulator's Files app starts empty, so there's no resume to choose.
- Only **Paste text** works.

Apple Intelligence also needs a supported iPhone on iOS 26.

You need a Mac with **Xcode 16 or newer**, or Xcode 26 to build the Apple Intelligence parts. A free Apple ID is enough. The app uses the team's deployed servers, so there's nothing to set up.

1. Get the code. The repo is private, so you need access on GitHub.
   ```sh
   git clone https://github.com/CS193V-Jarvis/Jarvis.git && open Jarvis/ios/CareerPilot.xcodeproj
   ```
2. **Signing (once).**
   1. Xcode → Settings → Accounts → **+** → your Apple ID.
   2. Click the blue **CareerPilot** project → **TARGETS: CareerPilot** → **Signing & Capabilities**.
   3. Set **Team** to *your name (Personal Team)*.
   4. Change **Bundle Identifier** to one only you use, for example `edu.cs193v.CareerPilot-yourinitials`.
3. **Run on your iPhone.**
   1. Plug it in, tap **Trust**, pick it at the top of Xcode and press **▶**.
   2. The first run fails, which is expected. On the phone, turn on **Settings → Privacy & Security → Developer Mode**, restart, and press **▶** again.
   3. If it says "Untrusted Developer": **Settings → General → VPN & Device Management** → your Apple ID → **Trust**.

   Free signing lasts 7 days; press **▶** again after that.
4. If a build fails after pulling, run **Product → Clean Build Folder** (⇧⌘K).

## Using it

- **Create account** with any email and a password of 8 or more characters. There's no demo account.
- **Setup:** build your profile from your resume, then pick interests.
- **Cloud AI:** off until you turn it on in **Profile → Where your AI runs**, which shows exactly what's sent. With it off, the AI uses Apple Intelligence, or simpler built-in answers.
- **Saving:** data is saved on the phone. It's also saved to your account, encrypted on the phone with a key from your password, so it comes back on another phone.

**What to try, tab by tab:**
- **Home:** your numbers, the Get started list, today's plan and **Ask Career Pilot**.
- **Discover:** Stanford events ranked for you, with AI briefs. **People** is for coffee chats: add a person, set a date, take notes before and after.
- **Profile:** goals, interests, start terms, skills, **Update from my resume**, and privacy settings.
- **Interview:** prep for each job: **Find prep online**, a prep brief, practice questions, **Start a mock interview** (with **Help me answer**), and **Practice with the coach**.
- **Jobs:** your applications, plus **open roles** from company career pages and internship lists. Open a role to tailor your resume or save it. Saved jobs get a cover letter, a follow-up and a prep brief.

## Tests

Install Node.js 22.18+, then run `npm install`. Run `npx playwright install chromium` too, for `npm test`.

| Command | Tests | Needs |
| --- | --- | --- |
| `npm run store:check` / `fuzz:check` | The app's logic, and the same with random input | Mac (Swift) |
| `npm run app:check` / `cloudcopy:check` | Resume reader and passwords / which account copy the phone trusts | Swift |
| `npm run agent:test` / `agent:fuzz` | The AI server's answer checks (no links, no made-up numbers, crisis replies) | Node |
| `npm run limits:test` / `jobs:test` | Rate limits and cost caps / job posting cleanup | Node |
| `npm run agent:check`, `jobs:check`, `userdata:check`, `authreturn:check` | Type checks for each server function | Node |
| `npm run contrast` | Text contrast (WCAG AA) | Python 3 |
| `npm run lint` / `npm test` | The web prototype: lint and browser tests | Node |

`backend:check` and `backend:check:prod` need the team's secrets. GitHub runs lint, the browser tests and a gitleaks secret scan on every push.

## Backend and secrets

| Tier | Neon project | Used when | Deploy |
| --- | --- | --- | --- |
| Production | `summer-lake-38311514` (branch `production`) | Every normal build | `npm run prod:deploy` |
| Development | `hidden-cherry-39210811` (branch `main`) | Run with `-useDevelopment YES` (Xcode → Edit Scheme → Run → Arguments) | `npm run dev:deploy` |

- **No production secrets are on laptops.** Deploys use your Neon sign-in, and the Anthropic key is set on Neon.
- Development's secrets are in a gitignored `.env.development`; `.env.example` lists the names. See [SECRETS.md](SECRETS.md).
- **To run your own backend:** `neon login`, then `neon link` to a new project. Copy `.env.example` to `.env.development` with `JARVIS_TIER=development`, run `npm run dev:deploy`, then `npm run jobs:refresh -- 25 fast`. Put your addresses in `ios/CareerPilot/Shared/AppEnvironment.swift`. Cloud AI setup: [`server/agent/README.md`](server/agent/README.md).

## Working on this repo

- Branch from `main`, open a pull request, and mention the issue it closes (`Resolves #N`).
- Don't commit your Xcode signing changes in `ios/CareerPilot.xcodeproj/project.pbxproj`.
- Turn on the gitleaks hooks once per clone: `brew install gitleaks && git config core.hooksPath .githooks`.
- Security findings: [SECURITY-AUDIT.md](SECURITY-AUDIT.md).
