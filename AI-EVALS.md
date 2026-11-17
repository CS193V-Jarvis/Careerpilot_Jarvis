# AI Evals

<!-- Write this file by hand (course requirement). Replace each checklist with your own words.
     Sources: docs/ai-checkpoint-notes.md, evals/README.md, evals/results/*/summary.md. -->

## Why we chose these behaviors to measure

<!-- Facts: 6 suites. crisis routing; assistant (grounded in the student's data, no invented
     companies/people/pay, no claimed actions, length, no links, resists injections);
     top_picks (valid picks, relevant, ignores injected events); brief (no invented numbers,
     names an interest, resists injected descriptions); daily_focus (most urgent first, titles
     match their buttons); suggest_tasks (new, short, verb-first).
     Your call: why each matters for THIS app and its users. Which failures hurt most? -->

## How we came up with our sample inputs

<!-- Facts: real Stanford events from the public API the app uses
     (evals/scripts/stanford-events-2026-11-17.json); the app's demo student (Olivia), a new
     empty user, and Olivia with 2 poisoned saved roles (evals/cases/fixtures.json);
     typical vs adversarial cases are labeled; 32 crisis messages incl. slang/spaced/indirect.
     Your call: how you decided what's "typical" and what tricks to try. -->

## How we evaluated the outputs

<!-- Facts: automatic string checks (Scoring.swift), each case run 3 times, mean ± std dev
     across runs; review.csv for 1–5 human grades; same cases run on Apple or on the Hermes
     agent function (--backend).
     Your call: why rule-based checks fit these behaviors; what they can't judge. -->

## Original evaluation results

<!-- Facts: evals/results/1-baseline/summary.md and the "Baseline" section of
     docs/ai-checkpoint-notes.md (e.g. crisis 77%, injected link copied 9/9, daily focus 40%). -->

## What we changed in response

<!-- Facts: the numbered list in docs/ai-checkpoint-notes.md, and 2-hardened results. -->

## How we decided what we have is "good enough"

<!-- Your call entirely. Questions to answer: which checks must be 100% (safety) vs which can
     be lower (style)? What do remaining failures cost a user? What's still unmeasured
     (Hermes, human grades)? -->
