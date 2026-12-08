---
name: tracking-plan
description: Create an analytics tracking plan for a feature or product — the questions to answer, metric formulas, and every event with its exact trigger, properties, types, identity rules and PII flags, plus an implementation QA checklist. Use when the user asks "what should we track", "instrumentation", "analytics events", "how will we measure this", "set up Amplitude/Mixpanel/PostHog/Firebase events", or when a spec has success metrics that no event yet measures.
---

# Tracking plan

Success metrics in a spec are useless if nothing records them. This turns metrics into events an engineer or coding agent can implement and QA.
Follow `~/.claude/skills/pm-team/PROTOCOL.md`. Output: `pm/specs/<feature>/tracking-plan.md` (or `pm/tracking-plan.md` for the whole product), plus `tracking-plan.csv` for import into analytics tools when asked.

## Steps

1. **Start from questions, not events.** From `pm/context.md` metrics and the spec's success metrics/guardrails, list the questions: "What share of new users create a reminder in week 1?" Each question gets a metric with a formula.
2. **Read what exists.** Search the code for current tracking (`track(`, `logEvent`, `analytics.`, `posthog`, `amplitude`, `mixpanel`, `Firebase`, `os_log` signposts) and any existing plan. Reuse event names; do not create duplicates of existing events.
3. **Design events** for the gaps. Rules:
   - Name: `object_action`, snake_case, past tense — `reminder_created`, `focus_session_ended`.
   - One event per meaningful user action or system outcome; variations go in properties, not new event names.
   - Every event has an exact trigger: "fires when the save request succeeds", not "when user saves".
   - Track both the attempt and the outcome where failure matters (`ai_summary_requested`, `ai_summary_shown`, `ai_summary_failed`).
4. **Properties** for each event: name, type, example, required yes/no, allowed values for enums.
   Standard properties on every event: `platform`, `app_version`, `user_id` or `anonymous_id`, `timestamp` (from the SDK).
5. **Privacy check per property.** No names, emails, free text typed by users, exact locations, or content of user documents in analytics. Mark each property `PII: no / pseudonymous / yes`. Any `yes` needs a reason and goes to `feature-privacy-review`. Respect the product's consent setting (no tracking before consent where required).
6. **Identity**: when anonymous becomes identified, how devices merge, what happens on logout and account deletion.
7. **Metric definitions** table linking each metric to its events and formula, with the time window and who is in the denominator.
8. **QA checklist** for the build brief: each event fires once per trigger (not on re-render), properties have the right types, no PII, works offline/queued, visible in the analytics debugger.

## Output format

```markdown
# Tracking plan — <feature>
Last updated: <date> · Analytics tool: <tool or TBD> · Owner: <name>

## Questions → metrics
| Question | Metric | Formula | Window | Events used |
|---|---|---|---|---|

## Events
### `reminder_created`
Trigger: <exact moment> · Platforms: iOS, web
| Property | Type | Example | Required | Allowed values | PII |
|---|---|---|---|---|---|

## Identity rules
## Funnels
<step 1 event> → <step 2 event> → ...
## QA checklist
## Changes to existing events
```

## Quality bar

- Every spec success metric maps to at least one event, or is flagged as unmeasurable with a reason.
- No event without a trigger an engineer could test.
- No property that contains user-typed text or contact details.
