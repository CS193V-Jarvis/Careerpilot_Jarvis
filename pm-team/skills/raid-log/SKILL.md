---
name: raid-log
description: Keep the project's RAID log in pm/raid.md — risks, assumptions, issues and dependencies, each with an owner, date, severity, status and next step — and run a weekly review of overdue, unowned and stale items. Use when the user asks "what's blocking launch", "what are the risks", "track this dependency", "we're waiting on…", "weekly PM review", when a spec or meeting surfaces risks or open assumptions, or before a go/no-go.
---

# RAID log

One list of everything that could stop or slow the work, so nothing lives only in someone's head or a chat thread.
Follow `~/.claude/skills/pm-team/PROTOCOL.md`. File: `pm/raid.md`.

## Types

- **Risk (R-)** — might happen and would hurt. Scored likelihood (1–3) × impact (1–3).
- **Assumption (A-)** — we're acting as if it's true but haven't proved it. Each has a way to test it.
- **Issue (I-)** — already happening and hurting now.
- **Dependency (DEP-)** — we need something from someone else (team, vendor, approval, App Store review) by a date.

## File format

```markdown
# RAID log
Last reviewed: <yyyy-mm-dd>

## Top items now
1. <ID> — <one line> — owner — due

| ID | Type | Feature | Description | Owner | Due / date | Score or severity | Status | Next step | Source |
|---|---|---|---|---|---|---|---|---|---|
| R-001 | Risk | smart-reminders | App Store review may reject background location use | Esther | 2026-12-20 | 2×3=6 | open | Read guideline 5.1.1, draft justification | prd.md#risks |
| A-001 | Assumption | — | Students check phone before laptop in the morning | pm-researcher | 2026-12-15 | test: 5 interviews | testing | Add to interview script | context.md |

## Closed
<items moved here with close date and outcome>
```

Status values: `open`, `testing` (assumptions), `mitigating`, `blocked`, `closed`. Issue severity: high / medium / low.

## Modes

**Build** from a spec, meeting notes, sprint, or a conversation: extract items, de-duplicate against existing ones, assign IDs. No owner known → `Owner: TBD` and it shows in the review.

**Update**: change status, add the date and what happened in the Next step cell; move closed items down with the outcome.

**Weekly review** (also run before any go/no-go):
1. Overdue items (due date passed, not closed).
2. Items with no owner or no due date.
3. Stale items (no change in 14+ days).
4. Risks with score ≥ 6 without a mitigation.
5. Assumptions a spec depends on that are still untested.
6. Dependencies due in the next 14 days.
Output: the refreshed **Top items now** (max 5), and a short list of asks: who needs to do what by when. Drafts of messages to owners are fine; sending them needs the user's yes.

**"What's blocking launch?"**: filter to the feature, show open issues, blocked dependencies, high risks, and untested assumptions the launch depends on — in that order.

## Quality bar

- Every item is one sentence a stranger understands.
- Every open item has an owner (or a visible TBD) and a date.
- Risks say what would happen, not just the worry: "If X, then Y happens to users/launch."
