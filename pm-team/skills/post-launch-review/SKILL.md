---
name: post-launch-review
description: Review a shipped feature against the goals in its spec — expected vs actual for each success metric and guardrail, segment cuts, qualitative feedback, confounders, and a keep / iterate / kill / need-more-data verdict with next actions. Use when the user asks "how did X do", "did the launch work", "should we keep this feature", "launch retro on results", 2–8 weeks after a release, or when a decision's revisit date arrives.
---

# Post-launch review

Closes the loop: the spec promised outcomes; this checks them and decides what happens next.
Follow `~/.claude/skills/pm-team/PROTOCOL.md`. Output: `pm/launches/<feature>/post-launch-review.md`.

## Inputs

1. The promise: `pm/specs/<feature>/prd.md` success metrics and guardrails, `ai-spec.md` quality thresholds, the related `pm/decisions.md` entry.
2. The measurement: `tracking-plan.md` definitions.
3. The data: from a connected analytics tool (Amplitude, Pendo, Mixpanel, a database) if available, or exports/numbers the user provides. **Never estimate or fill in numbers.** Missing numbers stay `TBD — need: <metric, period, source>`.
4. The voice: feedback, support tickets, reviews, interview notes, Granola meetings about the feature.
5. What else changed in the same period: other launches, marketing pushes, seasonality, outages, pricing changes.

## Steps

1. **Check timing and sample.** Launch date, days live, users exposed. If fewer than ~2 full weekly cycles or too few users to tell a real change from noise, say so and the verdict becomes `need more data` with the date to re-run.
2. **Scorecard** — one row per metric from the spec:
   | Metric | Definition | Baseline | Target | Actual | Δ vs baseline | Hit? | Confidence | Source |
   Confidence: high (experiment / clear before-after with enough volume), medium (before-after with possible confounders), low (small sample or proxy metric).
3. **Guardrails** — same table for metrics that must not get worse (retention, latency, cost, support volume, errors, AI thumbs-down rate).
4. **Segments** — cut the key metric by the segments in `pm/context.md` and by platform/new vs existing users. Look for a win in one segment hiding a loss in another.
5. **Adoption funnel** — saw it → tried it → used it again → kept using it. Where is the biggest drop?
6. **Qualitative** — top 3–5 themes with counts and one sourced quote each. Separate "it's broken" from "I don't want this".
7. **Confounders** — list what else could explain the numbers and how much it weakens the conclusion.
8. **Verdict**: `keep` (hit goals, no guardrail harm) · `iterate` (promising, fix named problems) · `kill / roll back` (missed and no credible path, or harmed a guardrail) · `need more data` (with re-run date). One paragraph of why. The verdict is a recommendation; the user decides.
9. **Next actions** — owner, date. Iterate → the 1–3 changes most likely to move the metric. Kill → rollback and comms plan.
10. **Hand-offs** — propose a `decision-record` entry for the verdict; add new risks/issues to `pm/raid.md`; update the feature's row in `pm/board.md`; note lessons for the next spec (e.g. "metric X was not instrumented").

## Quality bar

- Every Actual has a source and a date range.
- The verdict follows from the scorecard; if they seem to disagree, explain why.
- "Users love it" never appears without a count and a quote.
