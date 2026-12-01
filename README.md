# Career Pilot

An iPhone app that helps a college student run their job search: their profile and resume, open roles that fit, applications, interview practice, coffee chats and campus career events. It has an AI assistant that runs on **Claude** (through our own server) when the student turns the cloud AI on, and on **Apple Intelligence** on the phone otherwise.

> Formerly codenamed "Jarvis", so the repo and the web prototype (`jarvis-prototype.html`) keep that name.

| Folder or file | What it is |
| --- | --- |
| [`ios/`](ios/) | **The iPhone app** (SwiftUI, iOS 17 or later). Full setup and troubleshooting: [`ios/README.md`](ios/README.md) |
| [`server/`](server/) | The backend, as Neon Functions: `jobs` (open roles), `userdata` (the encrypted account copy), `agent` (the cloud AI, through Claude) and `authreturn` (sign-in return page) |
| [`evals/`](evals/) | The AI evals: test cases, scoring and results ([`evals/README.md`](evals/README.md)) |
| [`user-testing/`](user-testing/) | Notes from our user tests, one file per feature |
| [`jarvis-prototype.html`](jarvis-prototype.html) | The early clickable web prototype (one HTML file, demo data only) |
| [`product-spec.md`](product-spec.md), [`TECHNICAL.md`](TECHNICAL.md) | The product spec, and how the prototype works inside |
| `SECRETS.md`, `ENCRYPTION.md`, `COST-CONTROLS.md`, `SECURITY-AUDIT.md`, `AI-EVALS.md`, `AI-SAFETY.md`, `AI-CONSENT.md` | The checkpoint write-ups |

## Run the iPhone app

You need a **Mac** with **Xcode 16 or newer** (free in the Mac App Store). No paid Apple Developer account is needed. **Xcode 26** is needed to build the Apple Intelligence parts: with Xcode 16 the app still builds and runs, and its AI uses Claude (if turned on) or built-in answers.

You don't need to set up any servers: the app uses the team's deployed backend.

1. **Get the code.** The repo is private, so you need to have been added to it on GitHub.

   ```sh
   git clone https://github.com/CS193V-Jarvis/Jarvis.git
   cd Jarvis
   open ios/CareerPilot.xcodeproj
   ```

2. **Set up signing once.** Xcode → Settings → Accounts → **+** → sign in with your Apple ID. Then click the blue **CareerPilot** icon at the top of the file list → under **TARGETS** pick **CareerPilot** → **Signing & Capabilities**:
   - **Team:** *your name (Personal Team)*.
   - **Bundle Identifier:** change it to something only you use, for example `edu.cs193v.CareerPilot-yourinitials`. Each identifier belongs to one Apple ID, so the one in the project won't work for you.
3. **Run it in the simulator:** pick an iPhone simulator at the top of the Xcode window (any recent iPhone) and press **▶** (⌘R).
4. **Or on your own iPhone:** plug it in and tap **Trust**, pick it at the top of the window, and press **▶**. The first try fails; that's expected. On the phone, go to **Settings → Privacy & Security → Developer Mode**, turn it on and restart, then press **▶** again. If the phone says **"Untrusted Developer"**: **Settings → General → VPN & Device Management** → your Apple ID → **Trust**. Apps signed this way stop opening after 7 days; press **▶** again.

If the build fails after pulling new code, use **Product → Clean Build Folder** (⇧⌘K) and run again. More help: [`ios/README.md`](ios/README.md).

## Sign in

- **Create account:** on the first screen, pick **Create account** and use any email and a password of 8 or more characters. The app checks the password isn't common or in a known data breach.
- **Try the demo:** signs in to a shared demo account with sample data for a made-up student, Olivia. Everything on it is labeled as sample data, and its date is fixed at Tuesday, November 10. **Reset the demo** is in the **⋯** menu on Home.

A new account starts with a short setup: you can build your profile from a resume (a PDF or photo, or paste the text), then pick your interests. After that, Home shows a **Get started** list and an optional app tour.

**Turning on the cloud AI:** it's off until you turn it on in **Profile → Where your AI runs**. That screen shows exactly what each feature sends to Claude and what it never sends. With it off, the AI features use Apple Intelligence on iPhones that have it (iOS 26), or simpler built-in answers.

Your data is saved on the phone after every change. For a real account it's also saved, encrypted on the phone with a key made from your password, to your account, so it comes back on another phone or after reinstalling.

## What to try

The app has five tabs, and **Ask Career Pilot** (the assistant) is on Home.

1. **Home:** your numbers (applications, interviews, goals), the Get started list, today's time blocks and top 3, and **Ask Career Pilot**. Try "How's my job search going?", or ask it to help with a cover letter. It can suggest adding a to-do or saving a job, and nothing happens until you tap.
2. **Discover:** switch between **Events** and **People**.
   - **Events** are Stanford's public events, ranked for your interests, with a calendar of the next 3 weeks and a short AI brief for each event. Open one to register on Stanford Events, save it, or say it's not for you.
   - **People** is for coffee chats: **Add a person**, draft a coffee chat request, **Set up a coffee chat** (date and time), notes **Before the chat** and **After the chat**, then **We had the chat**.
3. **Profile:** career goals, what you're looking for (roles, locations, start terms; you can pick more than one term), education, interests, skills and strengths. **Update from my resume** reads a resume and suggests changes for you to tick. Further down:
   - **Where your AI runs**
   - **What Career Pilot remembers** (see it, turn it off or clear it)
   - **Check-ins** (reminders)
   - **Appearance**
   - **Account**
4. **Interview:** prep for each job you're interviewing for.
   - **Find prep online** searches trusted sites for that company and round.
   - **Prep brief**, practice questions, and a story bank.
   - **Start a mock interview** with an AI interviewer (by typing, or by voice on a real iPhone). **Help me answer** drafts an answer from your own stories.
   - **Practice with the coach** gives feedback on an answer.
5. **Jobs:** your applications by stage, and **open roles**: student roles collected from company career pages and public internship lists every 2 hours, matched to your interests.
   - **Filter** by term, place and kind of role (internship, new grad, co-op).
   - **Open a role** to **Tailor my resume for this role**, **Save to tracker**, or apply on the company's site.
   - **In your tracker:** **Draft cover letter**, **Draft follow-up**, **Prep brief**, and adding an interview date (which sets up the Interview tab).

## Running the tests

Install [Node.js](https://nodejs.org) 22.18 or newer (the scripts run TypeScript directly), then once:

```sh
npm install
npx playwright install chromium   # only for npm test
```

| Command | What it tests | Needs |
| --- | --- | --- |
| `npm run store:check` | The app's data logic: saving, profile, jobs, interviews, coffee chats, check-ins and more | Mac with Xcode (Swift) |
| `npm run app:check` | The resume reader on sample resumes, merging and password checks | Swift |
| `npm run fuzz:check` | The same logic with random input, to find crashes | Mac with Xcode (Swift) |
| `npm run cloudcopy:check` | Which encrypted account copy the phone trusts | Swift |
| `npm run agent:test` | The cloud AI server's checks on answers: no links, no made-up numbers, keywords really in the job post, crisis replies | Node |
| `npm run agent:fuzz` | The same checks with random and hostile input | Node |
| `npm run limits:test` | Rate limits and the daily cost caps | Node |
| `npm run jobs:test` | Reading and cleaning job postings | Node |
| `npm run agent:check`, `jobs:check`, `userdata:check`, `authreturn:check` | Type checks for each server function | Node |
| `npm run contrast` | Text contrast in the app's colors (WCAG AA) | Python 3 |
| `npm run lint`, `npm test` | The web prototype: lint, and browser tests with Playwright | Node |
| `evals/` | The AI evals, for Apple Intelligence and for Claude; see [`evals/README.md`](evals/README.md) | Mac with Xcode 26 for Apple Intelligence |

`npm run backend:check` and `backend:check:prod` test the live backend and need the team's development secrets, so they're for the team only.

GitHub runs `npm run lint`, `npm test` and a gitleaks secret scan on every push and pull request (`.github/workflows/`).

## Run the web prototype

The early prototype needs nothing installed: open `jarvis-prototype.html` in a browser. Or serve it with `python3 -m http.server 8000 --bind 127.0.0.1` and open <http://localhost:8000/jarvis-prototype.html>. It uses demo data and scripted chat replies, saved in your browser; **Reset the demo** at the bottom of the sidebar starts over.

## Run your own copy of the backend (optional)

The app works with the team's backend, so this is only for trying server changes.

1. Make a [Neon](https://neon.com) account, install the CLI (`npm i -g neon`) and sign in with `neon login`.
2. Create a project in `aws-us-east-2` and link this folder to it: `neon link`.
3. `cp .env.example .env.development`, set `JARVIS_TIER=development`, then `npm run dev:deploy`. This turns on Neon Auth, deploys the four functions and the job refresh schedule (`neon.ts`), and fills in the rest of `.env.development`.
4. Fill the job tables once: `npm run jobs:refresh -- 25 fast`.
5. Point the app at your project: put your function and Neon Auth addresses in `ios/CareerPilot/Shared/AppEnvironment.swift` (`neon functions list` prints them; they aren't secrets), and run the app with `-useDevelopment YES` (Xcode → Product → Scheme → Edit Scheme → Run → Arguments).
6. Optional, the cloud AI: add an Anthropic API key. See [`server/agent/README.md`](server/agent/README.md).

## Tiers and secrets

| Tier | Neon project | Used by |
| --- | --- | --- |
| **Production** | `summer-lake-38311514`, branch `production` | Every normal build of the app. Deployed with `npm run prod:deploy` |
| **Development** | `hidden-cherry-39210811`, branch `main` | The app run with `-useDevelopment YES`. Deployed with `npm run dev:deploy` |

- **No production secrets are on laptops.** `npm run prod:deploy` uses your Neon sign-in, Neon gives the functions their database connection, and production's Anthropic API key is set on Neon.
- Development's secrets are in each person's gitignored `.env.development`. `.env.example` lists the names, with no values.
- Coding agents can't read `.env` files or run Neon commands (`.claude/settings.json`).
- More in [SECRETS.md](SECRETS.md).

## Working on this repo

- Branch from `main` (`feature/<thing>` or `fix/<thing>`), open a pull request, and mention the issue it closes (`Resolves #N`).
- Keep your Xcode signing changes out of commits. Your Team and Bundle Identifier are saved in `ios/CareerPilot.xcodeproj/project.pbxproj`; if everyone commits their own, every pull conflicts. Uncheck that file in GitHub Desktop, or `git add` only the files you meant to change.
- Turn on the secret-scanning hooks once per clone: install [gitleaks](https://github.com/gitleaks/gitleaks) (`brew install gitleaks`), then `git config core.hooksPath .githooks`. They scan each commit and each push. The rules are in `.gitleaks.toml`.

## Security

See [SECURITY-AUDIT.md](SECURITY-AUDIT.md) for the latest security audit and its findings (GitHub issues labeled `security`).
