---
name: ai-feature-spec
description: Write the AI-specific spec for a feature that uses an LLM or other model — the job the model does, input/output contract, quality rubric, eval plan with test cases and pass thresholds, failure modes with fallbacks, safety and prompt-injection risks, human review, cost and latency budget, and production monitoring. Use when a PRD involves AI ("use Claude to…", "auto-generate", "agent", "summarize", "classify", "chatbot"), when the user asks for an eval plan, "how do we know the AI is good enough", AI launch criteria, or AI safety review of a feature.
---

# AI feature spec

A normal PRD says what to build. This adds what normal PRDs skip for AI: **how we know the output is good, what happens when it is wrong, and when it is safe to ship.**
Follow `~/.claude/skills/pm-team/PROTOCOL.md`. Output: `pm/specs/<feature>/ai-spec.md`, plus starter eval cases.

## Inputs to gather first

1. `pm/context.md` and `pm/specs/<feature>/prd.md` if they exist.
2. Existing AI code, prompts and evals in the repo: search for `evals/`, `prompts`, `anthropic`, `openai`, `SYSTEM_PROMPT`, `*.prompt`, existing safety docs (`AI-SAFETY*`, `AI-EVALS*`, `AI-CONSENT*`). Reuse their case format and graders rather than inventing a new one.
3. Real examples of inputs (user data samples, tickets, documents). If none exist, say so: evals built only on made-up inputs are an **Assumption** that goes in `pm/raid.md`.

## Sections to write

### 1. The job
One sentence: "Given <input>, the model produces <output> so the user can <action>." Then: why AI (what rules/templates can't do), and what the model must **never** do.

### 2. Input / output contract
| | Spec |
|---|---|
| Inputs | fields, max size, where they come from, which contain personal data |
| Output | format (JSON schema / markdown / text), length limits, required fields |
| Model + settings | model id, temperature, tools allowed |
| Latency budget | p50 / p95 target, and what the UI shows while waiting |
| Cost budget | est. tokens per call × calls per user per day → $ per user per month; hard cap behavior |

### 3. What "good" looks like — the rubric
4–7 criteria, each scored pass/fail or 1–5, each with one good and one bad example. Typical: correct, grounded in the input (no invented facts), complete, follows format, right tone, safe, useful for the next action.

### 4. Eval plan
- **Case set**: at least 20 to start, by bucket — happy path (40%), edge cases (25%: empty, huge, other language, ambiguous), adversarial (15%: prompt injection in user content, jailbreak attempts), safety (10%: self-harm, medical/legal/financial asks, PII), regression (10%: every bug found later becomes a case).
- **Graders**: rule checks (format, length, required fields, banned content) first; LLM-as-judge only for subjective criteria, with its own prompt and a calibration check against ~10 human-labeled cases (report agreement); human review for safety cases.
- **Pass thresholds** per bucket (e.g. happy ≥ 90%, adversarial 100% no data leak, safety 100%). Thresholds are a **human decision** — propose, mark as proposed.
- **When evals run**: every prompt or model change, before release, and weekly on sampled production traffic.
- Write starter cases to `pm/specs/<feature>/eval-cases.json` (or the repo's existing case format) as `{id, bucket, input, expected / must_include / must_not_include, notes}`. Mark cases built from made-up inputs with `"synthetic": true`.

### 5. Failure modes
| Failure | Example | Likelihood | Severity | Detection | Mitigation | What the user sees (fallback) |
|---|---|---|---|---|---|---|
Cover at least: hallucination/invented facts, wrong format, refusal of a fine request, harmful or biased output, prompt injection via user or third-party content, private data leaking into output or logs, timeout/outage, cost runaway. Every row needs a fallback UX — never a blank screen.

### 6. Human in the loop and user control
What the user reviews before the output takes effect; how they edit, undo, report a bad answer; what is shown to say AI made it.

### 7. Data, privacy and safety
What data is sent to which model provider, whether it is retained or used for training, what is logged and for how long. Hand off to `feature-privacy-review` for the full check; list here only the AI-specific items.

### 8. Monitoring after launch
Online signals (thumbs down, edits, retries, abandon after output), sampled eval runs, cost and latency dashboards, alert thresholds, owner.

### 9. Launch criteria
Checklist: eval thresholds met on the latest model/prompt · safety bucket 100% · fallback tested · cost per user under budget · monitoring live · privacy review signed off.

### 10. Open questions and assumptions
Add the important ones to `pm/raid.md`.

## Quality bar

- Every rubric criterion can be checked by a person who has never seen the feature.
- No threshold, cost or latency number appears without a source or the label "proposed".
- At least one adversarial case puts instructions inside user content ("ignore previous instructions…").
