---
name: product-context
description: Create, update or check the shared product context file (pm/context.md) that every PM skill and PM agent reads first — product one-liner, users, problem, goals, metrics with baselines, current bets, constraints, competitors, glossary. Use when starting PM work on a project, when the user says "set up the PM team", "here's my product", "update our goals/metrics", when another PM skill finds pm/context.md missing or stale, or when facts about the product change.
---

# Product context

One file, `pm/context.md`, holds what every PM task needs to know about the product, so no skill has to ask "what's your product?" again.
Follow `~/.claude/skills/pm-team/PROTOCOL.md`.

## Modes

- **Create** — no `pm/context.md` yet.
- **Update** — the user gives new facts ("our north star is now…", "we dropped Android").
- **Check** — another skill asks whether the context is good enough. Report missing or stale sections (`Last checked` older than 30 days, TBDs in Goals or Metrics).

## Create

1. **Prefill from what exists before asking anything.** Look for: `README*`, `product-spec*`, `PRD*`, `docs/`, `pm/`, pitch decks, app store text, `package.json`/project names, recent meeting notes (Granola, if connected) and memory files. Note the source of every prefilled line.
2. **Ask only for the gaps**, at most 5 questions per round, most important first: who the user is, the problem, the one metric that shows success, the current top bets, hard constraints.
3. **Write `pm/context.md`** with the template below. Unknowns stay as `TBD — need: …`. Keep it under ~150 lines; link out for detail.
4. Create empty `pm/decisions.md`, `pm/raid.md` and `pm/board.md` with headers if missing (see `decision-record`, `raid-log`, `pm-team`).
5. Reply with: what you filled from sources, what is still TBD, and the 3 TBDs that matter most.

## Template

```markdown
# Product context — <Product name>
Last updated: <yyyy-mm-dd> · Last checked: <yyyy-mm-dd> · Owner: <person>

## One-liner
<Product> helps <specific user> <do job> so they <outcome>, unlike <alternative>.

## Users
| Segment | Who exactly | Job they hire us for | Size / share | Evidence |
|---|---|---|---|---|

Primary segment right now: <one>.

## Problem
The pain, in the user's words if we have them (quote + source).

## Goals and metrics
North star: <metric> — definition: <formula> — baseline: <value, date, source> — target: <value by date>
| Metric | Definition | Baseline (date) | Target (date) | Source of data |
|---|---|---|---|---|
Guardrails (must not get worse): ...

## Current bets (now / next)
| Bet | Why we believe it | Stage (discover / spec / build / launched) | Link |
|---|---|---|---|

## Platforms and surfaces
iOS / web / extension / API ... and which is primary.

## Constraints
- Team and time: ...
- Tech: ...
- Legal / privacy / AI policy: ... (link to policies)
- Budget / cost limits: ...

## Competitors and alternatives
| Name | What users use it for | Where we win | Where we lose |
|---|---|---|---|

## Glossary
| Term | Means |
|---|---|

## Sources
- <path or link> — what it told us
```

## Update

Change only the affected section, bump `Last updated`, and add a line to a `## Change log` at the bottom (`yyyy-mm-dd — what changed — why/source`).
If a change reverses an earlier decision (e.g. new primary segment), suggest a `decision-record` entry.

## Quality bar

- The one-liner names a specific user, not "everyone".
- Every metric has a definition and a data source, or an explicit TBD.
- No adjectives standing in for facts ("fast-growing", "loved by users") without a number and source.
