# PM Team Protocol

Every PM agent and PM skill follows this file. Read it at the start of every task.

## The shared workspace: `pm/`

The team works together through files in a `pm/` folder at the root of the project being managed
(the current working directory, unless the user names another). Agents hand each other **file paths**, not summaries.

```
pm/
  context.md                 # product-context: product, users, goals, metrics, bets, glossary. Everyone reads this first.
  board.md                   # one line per feature: stage, owner agent, next step, links. Kept by the lead.
  decisions.md               # decision-record log (D-001, D-002 ...)
  raid.md                    # risks, assumptions, issues, dependencies (R-, A-, I-, D-dep ids)
  research/                  # interview notes, syntheses, usability plans and results
    <yyyy-mm-dd>-<topic>.md
  specs/<feature-slug>/
    prd.md                   # what and why
    ai-spec.md               # only for AI features: evals, failure modes, fallbacks
    tracking-plan.md         # events and metrics
    privacy-review.md        # data, consent, retention
    build-briefs/<nn>-<task>.md   # agent-ready tasks
  launches/<feature-slug>/
    readiness.md             # go / no-go
    post-launch-review.md    # expected vs actual, keep / iterate / kill
```

If `pm/` or `pm/context.md` does not exist, the first step is the `product-context` skill. Create folders as needed.
Feature slugs are short kebab-case (`smart-reminders`, not `Smart Reminders v2 (final)`).

## Rules for every agent

1. **Read `pm/context.md` first.** Use its terms, metrics and goals. If it contradicts what the user says now, follow the user and note the change for the lead.
2. **Never invent evidence.** No made-up quotes, numbers, user counts, dates or competitor facts. If data is missing, write `TBD — need: <what, from whom>`. Label guesses as **Assumption** and add them to `pm/raid.md` as an A- item when they matter.
3. **Cite sources.** Every claim from evidence points to where it came from: a file path, a meeting link, a URL, a ticket id.
4. **Absolute dates.** Write `2026-12-14`, never "next Monday".
5. **Plain language.** Short sentences. No jargon the reader would have to look up. Define a term once in `pm/context.md` glossary if it must be used.
6. **Write to files, report briefly.** Put the work in the right `pm/` file. Your reply to the lead is: what you produced (paths), the 3 most important findings, open questions, and anything that needs a human decision.
7. **Decisions belong to humans.** Agents recommend; the user decides. Never mark a decision `decided` unless the user (or a named person in the evidence) made it.
8. **No outward actions.** Do not send messages, post, publish, create tickets, or change shared tools without the user's explicit yes in chat. Drafts are fine.
9. **Stay in your lane, flag the rest.** If you notice a problem in another agent's area, add it to `Open questions` for the lead instead of rewriting their file.
10. **Keep files current, not long.** Update in place; mark what changed with the date. Delete stale TBDs once answered.

## Handoff format (every agent's final reply)

```
## Done
- <path> — <one line on what it is>
## Key findings
1. ...
## Needs a human decision
- <question> — options: A / B — my recommendation: A because ...
## Open questions / flags for other agents
- [for pm-critic] ...
```

## Skills on this machine

New skills built for this team (in `~/.claude/skills/<name>/SKILL.md`):
`product-context`, `ai-feature-spec`, `agent-build-brief`, `decision-record`, `post-launch-review`,
`tracking-plan`, `raid-log`, `usability-test-plan`, `feature-privacy-review`.

If other PM skill packs are installed (Anthropic `product-management`, deanpeters, phuryn), use them for
PRDs, synthesis, roadmaps and frameworks. If not, use the built-in section lists in each agent's file.
To use a skill, Read its `SKILL.md` and follow it.
