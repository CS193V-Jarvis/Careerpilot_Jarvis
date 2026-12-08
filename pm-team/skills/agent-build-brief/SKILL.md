---
name: agent-build-brief
description: Turn a PRD, spec or feature idea into one or more build briefs a coding agent (Claude Code, Codex, Cursor) or engineer can execute without guessing — goal, files to touch and not touch, steps, testable acceptance criteria, verify commands, stop-and-ask conditions. Use when the user says "hand this to Claude Code", "make tickets", "break this into tasks", "write the build prompt", "agent-ready", or after a spec is approved and work is ready to start.
---

# Agent-ready build brief

A spec explains the why. A build brief is the instruction a coding agent runs. Agents do exactly what is written and guess at the rest, so the brief removes guesses.
Follow `~/.claude/skills/pm-team/PROTOCOL.md`. Output: `pm/specs/<feature>/build-briefs/<nn>-<task-slug>.md`, one file per task, plus an index.

## Steps

1. **Read** `pm/context.md`, the feature's `prd.md`, `ai-spec.md`, `tracking-plan.md`, `privacy-review.md` if present, and open RAID items for the feature.
2. **Read the code.** Find the real files, modules, patterns and test setup the work touches (search names from the spec; read README/CLAUDE.md/AGENTS.md for conventions; find how tests run). Never write a file path you have not seen; if a new file is needed, say where it goes and which existing file to copy the pattern from.
3. **Split** into tasks that each fit roughly half a day to one day of agent work, ship something testable, and can be reviewed on their own. Order them; mark which can run in parallel (no shared files).
4. **Write each brief** with the template below.
5. **Self-check** each brief against the quality bar; fix before handing over.
6. **Index**: `build-briefs/README.md` — table of tasks, order, dependencies, parallel-safe yes/no, status.

## Template

```markdown
# <nn> — <Task title>
Feature: <slug> · Spec: <path> · Depends on: <task ids or none> · Parallel-safe: yes/no

## Goal
One sentence: after this task, <who> can <do what>.

## Context the agent needs
- Why (2 lines max, link to spec section)
- Key terms (link glossary)
- Existing patterns to follow: <file:line> — <what to copy>

## Scope
In: ...
Out (do not do): ...

## Files
Change: <path> — <what>
Create: <path> — <what, modeled on <path>>
Do not touch: <paths> — <why>

## Steps
1. ...

## Acceptance criteria (each one testable)
- [ ] Given <state>, when <action>, then <observable result>.
- [ ] Tracking: event `<name>` fires with <props> (from tracking-plan.md)
- [ ] AI: eval suite <name> passes at thresholds in ai-spec.md (if relevant)
- [ ] Privacy: <requirement from privacy-review.md> (if relevant)

## Verify
Commands to run and what passing looks like: `<test command>`, `<lint>`, manual check steps.

## Constraints
No new dependencies without asking · keep public APIs stable · follow existing style · no secrets in code · <project-specific>

## Stop and ask if
- The spec and the code disagree
- A change is needed in a "do not touch" file
- Acceptance criteria can't be met as written
- <task-specific risks>

## Done means
All criteria checked, verify commands pass, a short summary of what changed and anything left undone.
```

## Quality bar

- No vague words in criteria: "fast", "nice", "robust", "handle errors properly" → replace with a number or an observable behavior.
- Every criterion can be checked by someone who did not write it.
- Every file path exists (or is marked Create with a model file).
- The brief stands alone: an agent with no chat history could do it.
- Under ~120 lines. Longer means split the task.
