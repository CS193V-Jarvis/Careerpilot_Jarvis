# The jobs function

A Neon Function that collects real student roles (internships, new grad, co-ops, apprenticeships) from company careers pages, for the iPhone app's **Open roles for you** on the Jobs tab.

## How it works

- **Where the jobs come from.** About 65 companies, listed in `src/boards.ts`, plus the [Simplify / Pitt CSC](https://github.com/SimplifyJobs) Summer 2027 internship and new grad lists on GitHub: thousands of software, AI and data, hardware, product and quant roles from many companies (including Google, Apple and Goldman Sachs), updated daily. Every role on those lists counts as a student role, and Simplify's category becomes an interest area.
- **Smaller companies, found automatically.** Each time a Simplify list is refreshed, the function saves every Greenhouse and Lever board its links point to (about 435 companies so far, many of them small) in `job_found_boards`, and then reads each one's whole careers page like the hand-picked ones. That picks up their marketing, operations, finance and lab roles too, which the Simplify lists leave out. Their roles are labeled from the title alone. A found board that stops working is retried once a day. Many companies run their careers page on Greenhouse or Lever, which publish open jobs as free public data. Big companies often use Workday, and the function uses the same search their careers site uses. Workday limits how fast you can ask, so those requests go one at a time with a pause between.
- **Every 2 hours.** The `refresh-jobs` schedule in `neon.ts` calls `POST /refresh`. Each run refreshes the boards that were refreshed longest ago, for up to 9 minutes. With about 500 boards, each one is refreshed every few hours. A board that fails keeps its last postings.
- **Matching.** `src/match.ts` decides which titles are student roles, which interest areas they match (the ids from the app's `InterestCatalog.swift`), and whether they're in the US.
- **Map locations.** `src/geo.ts` turns each role's location text ("Hawthorne, CA", "CA-Los Angeles", "San Francisco, CA; Seattle, WA") into map points, using the US Census Bureau's list of US places in `src/places.ts` (public domain; rebuild it with `scripts/make-places.py`). About 93% of US roles get a point; the rest say only "Remote" or a state. The app uses these for "Roles near you", working out distances on the phone so the user's city is never sent to the server.
- **Saved in Postgres.** The `job_postings` and `job_boards` tables in the Jarvis-Dev database (`production` branch). The function creates them if they're missing.
- **The app reads `GET /roles?areas=software,data`.** Signed-in users only: the app sends a Neon Auth token. `GET /` shows how many roles and boards there are, for checking it's working.

## Commands (from the project folder)

| Command | What it does |
| --- | --- |
| `npm run prod:deploy` | Deploys production (`neon deploy --branch production --no-env-pull`; no secrets file needed) |
| `npm run dev:deploy` | Deploys the development tier (its own Neon project; reads `.env.development`) |
| `npm run jobs:refresh` | Refreshes every board right now, from your computer (takes about 30 minutes) |
| `npm run jobs:refresh -- 20 fast` | Same, but skips the slow Workday companies (about 2 minutes) |
| `npm run jobs:check` | Checks the TypeScript for mistakes |
| `neon functions get jobs` | Prints the function's URL |
| `neon logs query --source function --since 2h` | Shows what the last runs did |

## Adding a company

Find its board in a job link from its careers page, then add a line to `src/boards.ts` with the interest areas it hires for (its main area first):

- `boards.greenhouse.io/NAME` or `job-boards.greenhouse.io/NAME`: Greenhouse, board `NAME`
- `jobs.lever.co/NAME`: Lever, board `NAME`
- `https://TENANT.wd5.myworkdayjobs.com/SITE/job/...`: Workday, board `TENANT`, `wd: "wd5"`, `site: "SITE"`

Then run `npm run prod:deploy` (and `npm run dev:deploy` for the development tier).

## Limits

- Workday's search isn't an official API, so a company can change it or start blocking it. Its `job_boards` row then shows `ok = false` with the error, and its old postings stay until it works again.
- The Simplify lists don't state a license. The function only reads them and links to each company's own posting. Companies on no public list (McKinsey, Deloitte) can't be included.
- When the Summer 2028 lists start (usually around next summer), change `Summer2027-Internships` in `src/boards.ts`.
- Postings can close at any time. The app always sends you to the company's own page to apply.
