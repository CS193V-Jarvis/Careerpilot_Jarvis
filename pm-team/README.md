# PM Team

A team of PM agents for Claude Code that work together through a shared `pm/` folder in whatever project you're managing.

## How to use

In any project, in Claude Code:

- `/pm-team set up` — creates `pm/context.md` (asks you a few questions, prefills from your docs)
- `/pm-team should we build <idea>?` — research + strategy → options → you decide
- `/pm-team spec <feature>` — PRD, AI spec, tracking plan → independent review + privacy review → fixes → your approval → build briefs for coding agents
- `/pm-team is <feature> ready to launch?` — go / no-go
- `/pm-team how did <feature> do?` — post-launch review → keep / iterate / kill
- `/pm-team weekly review` — risks, overdue items, decisions to revisit, board update

Or call any skill or agent on its own ("use the tracking-plan skill for…", "have pm-critic review specs/x/prd.md").

## Who's on the team

| | Role | Skills |
|---|---|---|
| `pm-team` (skill, runs in your main session) | Lead: routes work, runs agents in parallel, keeps `pm/board.md`, brings decisions to you | product-context, decision-record |
| `pm-researcher` | Users, interviews (Granola), feedback, usability tests | usability-test-plan |
| `pm-strategist` | Market, competitors, prioritization, roadmap, options | decision-record |
| `pm-spec-writer` | PRD, AI spec + evals, tracking plan | ai-feature-spec, tracking-plan |
| `pm-critic` | Independent review, privacy review | feature-privacy-review |
| `pm-delivery` | Build briefs, RAID log, sprints, built-vs-spec, launch readiness | agent-build-brief, raid-log |
| `pm-analyst` | Metrics, tracking checks, A/B, post-launch review | post-launch-review |

All agents follow [skills/pm-team/PROTOCOL.md](skills/pm-team/PROTOCOL.md): read context first, never invent evidence, cite sources, write to `pm/` files, no outward actions without your yes, and the user makes decisions.

## Install

Source lives here; `install.sh` symlinks it into `~/.claude/skills` and `~/.claude/agents` so it works in every project. Edits here take effect immediately.

```bash
./install.sh
```

Optional skill packs the agents use when present: Anthropic `product-management` plugin (write-spec, synthesize-research, roadmap-update, metrics-review, sprint-planning, competitive-brief, stakeholder-update).
