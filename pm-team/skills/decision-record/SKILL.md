---
name: decision-record
description: Log, find and revisit product decisions in pm/decisions.md — what was decided, options considered, why, who decided, what it changes, and when to revisit. Use when the user says "we decided", "let's go with", "log this decision", "why did we…", "what did we decide about…", after a meeting where choices were made, when a recommendation is accepted, or to review decisions that are due for a revisit.
---

# Decision record

Teams (and agents, between sessions) forget why things were decided. This log is the memory.
Follow `~/.claude/skills/pm-team/PROTOCOL.md`. File: `pm/decisions.md`.

## File format

```markdown
# Decisions
| ID | Date | Decision | Status | Decided by | Revisit |
|---|---|---|---|---|---|
| D-001 | 2026-12-07 | Ship Chrome extension before iPad app | decided | Esther | 2027-02-01 or if extension WAU < 200 |

---
## D-001 — Ship Chrome extension before iPad app
- **Date:** 2026-12-07 · **Status:** proposed | decided | superseded by D-0xx | reversed
- **Decided by:** <name> · **Consulted:** <names / agents>
- **Context:** the situation and the question, 2–4 lines.
- **Options considered:**
  | Option | For | Against |
  |---|---|---|
- **Decision:** what we will do, in one sentence.
- **Why:** the deciding reasons, with evidence links.
- **What it changes:** specs, roadmap, RAID items, metrics affected.
- **Revisit:** date and/or trigger ("if X happens").
- **Sources:** meeting link, doc, data.
```

Summary table at the top, newest last; full entries below. IDs never get reused.

## Modes

**Log** — from the user's words or an accepted recommendation.
1. Fill every field you can from evidence. Missing `Decided by` → status stays `proposed`.
2. If it reverses or changes an earlier decision, set the old one to `superseded by D-0xx` and link both ways.
3. Update anything it changes: `pm/board.md`, `pm/context.md` (bets, metrics), RAID items. List what you touched.

**Extract from a meeting** — notes, a transcript, or Granola.
1. Find statements that commit to a choice ("let's", "we'll go with", "agreed", "not doing").
2. Propose entries as `proposed`, each with the exact source location. Ask the user to confirm before marking any `decided`.
3. Separate action items: those go to `raid-log` (as issues/dependencies) or the board, not here.

**Find** — "why did we…", "did we ever decide…". Search the log; answer with the entry ID and its Why. If nothing is logged, say so plainly and offer to log it now.

**Revisit review** — list decisions whose revisit date has passed or whose trigger may have fired (check metrics in `pm/context.md` or latest `post-launch-review`). For each: keep, change, or need data.

## Quality bar

- The Decision line is one sentence a newcomer understands.
- At least two options listed — "do nothing" counts.
- Every decided entry names a person.
- Every entry has a revisit date or trigger.
