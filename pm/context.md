# Product context — CareerPilot
Last updated: 2026-12-07 · Last checked: 2026-12-07 · Owner: Esther

## One-liner
CareerPilot helps early-career job seekers find roles that fit, apply, and prepare for interviews in one iPhone app, with an AI helper at each application stage — unlike juggling a spreadsheet, job boards and a general chatbot.
(Source: README.md; segment per Esther, 2026-12-07 → D-001)

## Users
| Segment | Who exactly | Job they hire us for | Size / share | Evidence |
|---|---|---|---|---|
| Early-career job seekers (primary) | Students looking for internships and first jobs, recent grads, early career switchers | Keep track of applications and get each one to the next stage | TBD — need: target count for the pilot | Esther, 2026-12-07 (D-001) |
| Stanford students (current testers) | The CS193V team and classmates | Same, plus Stanford career events | 4 team testers so far | user-testing/README.md |

Primary segment right now: early-career job seekers. Note: Discover only shows Stanford events today (README.md), so non-Stanford users get less value there — see R-001.

## Problem
TBD — need: the problem in job seekers' own words. User tests so far (user-testing/*.md) are usability tests by team members, not problem interviews with target users.
Working assumption (A-001): job seekers lose track of applications and don't know what to do at each stage; general chatbots give advice but don't know their applications.

## Goals and metrics
Goal for the next few weeks: real job seekers using the app (TestFlight pilot), not only the class demo. (Esther, 2026-12-07 → D-002)
North star: TBD — strategist to propose options. Candidates: applications moved forward per active user per week; weekly active users doing a career task; interview practice rounds completed.
| Metric | Definition | Baseline (date) | Target (date) | Source of data |
|---|---|---|---|---|
| AI crisis check accuracy | real crisis messages caught, harmless look-alikes not flagged | 100% of 40 cases (2026-11-29) | stay 100% | docs/ai-evals-results.md |
| Assistant chat eval pass rate | eval checks passed, `assistant` suite | Claude 100%, Apple 77% (2026-11-29) | TBD | docs/ai-evals-results.md |
| Today's focus eval pass rate | `daily_focus` suite | Claude 80%, Apple 20% (2026-11-29) | TBD | docs/ai-evals-results.md |
| Product usage metrics | — | none: no analytics events in the app yet (TBD — confirm) | — | — |
Guardrails (must not get worse): crisis check 100%; no student name or unneeded personal data sent to the cloud AI (#260, AI-CONSENT.md); AI cost limits in COST-CONTROLS.md.

## Current bets (now / next)
| Bet | Why we believe it | Stage | Link |
|---|---|---|---|
| AI job helpers by stage: Job Reader, cover letter draft + "strengthen this line", mock interviewer, coach, "Help me answer" | Help at each stage is the product's core promise (README) | building (branch `evals/quality-and-new-features`, evals written) | ios/CareerPilot/AI/JobAgents.swift, evals/cases/{job_reader,cover_letter,interviewer,coach,draft_quality}.json |
| Open roles matched to the Career Profile | Best match + why it fits (#75) | launched (team-tested) | user-testing/jobs.md |
| Discover: Stanford events with AI briefs, coffee-chat People | — | launched (team-tested) | user-testing/discover.md |
| Real-user pilot (TestFlight) | Goal D-002 | idea | — |

## Platforms and surfaces
iPhone app (SwiftUI, iOS 17+); Apple Intelligence features need iOS 26 on a supported iPhone. Server: Neon Functions (`jobs`, `userdata`, `agent`, `authreturn`). Early web prototype `jarvis-prototype.html` is retired.

## Constraints
- Team and time: 4 people (Esther, Talia, Alex, Emelina), CS193V course timeline. Pilot date TBD.
- Tech: cloud AI = Claude through the `agent` function, off until the student turns it on; on-device fallback = Apple Intelligence; AI parts hidden on phones without either (README.md).
- Legal / privacy / AI policy: AI-CONSENT.md, AI-SAFETY.md, ENCRYPTION.md (account data encrypted on the phone with a password-derived key), SECRETS.md, SECURITY-AUDIT.md.
- Budget / cost limits: COST-CONTROLS.md — per account 60 AI calls/hour, 300/day; 2,000 AI requests/day for everyone; 4,096-token answers; Find prep 20 web searches/day.
- Distribution: free Apple ID signing lasts 7 days — a real-user pilot needs TestFlight (paid Apple Developer account) — see DEP-001.

## Competitors and alternatives
TBD — strategist to fill with sources. Likely alternatives: Handshake, LinkedIn, Simplify/Teal/Huntr application trackers, ChatGPT/Claude for cover letters and practice, school career centers.

## Glossary
| Term | Means |
|---|---|
| Cloud AI | Claude via our `agent` Neon Function; opt-in in Profile → Where your AI runs |
| Apple AI / on-device | Apple Intelligence model on the phone; the fallback |
| Job Reader | AI that reads a job posting and pulls out what matters |
| Help me answer | AI help drafting an answer during a mock interview |
| Career Profile | the student's goals, interests, start terms and skills, built from the resume |
| Jarvis | old codename (repo name) |

## Sources
- README.md — product, tabs, AI setup
- user-testing/README.md and feature files — 6 team usability tests, Nov 2026
- docs/ai-evals-results.md, AI-EVALS.md, AI-SAFETY.md, AI-CONSENT.md, COST-CONTROLS.md
- docs/merged-prs.md — history incl. pivot to Career Pilot (#21, 2026-11-14)
- product-spec.md — OUT OF DATE (accountability-agent era); do not use for current product facts
- Esther's answers, 2026-12-07

## Change log
- 2026-12-07 — created by pm-team setup
