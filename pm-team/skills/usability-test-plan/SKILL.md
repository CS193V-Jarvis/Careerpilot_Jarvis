---
name: usability-test-plan
description: Plan and analyze a task-based usability test of a prototype, design or live feature — research questions, participant criteria and screener, realistic task scenarios with success criteria, a moderator script with non-leading follow-ups, consent, a note-taking grid, and an analysis template with success rates and severity-rated findings. Use when the user says "test this prototype", "usability test", "user test the flow", "see if people can figure out…", "Figma/prototype testing", or wants to analyze usability session notes.
---

# Usability test plan

Discovery interviews ask about people's lives. Usability tests watch people try to **do tasks** with your design. Different script, different analysis.
Follow `~/.claude/skills/pm-team/PROTOCOL.md`. Output: `pm/research/<yyyy-mm-dd>-usability-<feature>.md` (plan), then `...-results.md` (analysis).

## Plan

1. **Goals.** 2–4 research questions the test must answer, tied to a decision: "Can first-time users set a reminder from a syllabus in under 2 minutes without help? → decides whether we ship auto-import as the default."
2. **What's being tested.** Link to prototype/build, which flows, known gaps in the prototype (so they aren't reported as findings).
3. **Participants.** Criteria from the primary segment in `pm/context.md`; 5 per distinct segment is usually enough to find the big problems. Include at least one person who uses assistive tech or has the accessibility needs relevant to the product, when possible. Screener: 4–6 questions, no question that reveals the "right" answer.
4. **Format.** Moderated / unmoderated, remote / in person, session length (30–45 min), recording, incentive.
5. **Consent.** Plain consent text: what's recorded, who sees it, how long it's kept, that they can stop any time, that we're testing the design, not them.
6. **Tasks** — 3–6, ordered as a real user would meet them. For each:
   | # | Scenario (what the participant reads) | Success = | Max time | What we're learning |
   Scenarios give a goal and context, never the UI words: "Your bio class just posted the syllabus. Make sure you won't miss the first problem set." — not "Click Import Syllabus".
7. **Script.**
   - Intro (2 min): thanks, we're testing the design, think aloud, no wrong answers, consent.
   - Warm-up (3 min): 2 questions about their current way of doing the job.
   - Tasks: read scenario → observe → only neutral prompts ("What are you looking for?", "What do you expect to happen?", "What would you do if I weren't here?"). Never help unless stuck past max time; note that as a fail.
   - After each task: ease rating 1–7 ("How easy or hard was that?") + "Why that number?"
   - Wrap-up: "What was most confusing?", "If you could change one thing…", optional SUS questionnaire.
8. **Note grid** for observers: participant × task → success (yes / with help / no), time, path taken, errors, quotes (verbatim, with timestamp).
9. **Logistics**: dates, who moderates, who notes, where results go.

## Analyze (when notes or transcripts come back)

1. Per task: success rate (n of N), median time, average ease rating. Small samples — report counts, not percentages alone.
2. Findings: each a problem statement with evidence ("4 of 5 looked for import under Settings first — P2, P3, P4, P5, quotes …").
3. Severity: 4 = blocks task, 3 = major delay or wrong result, 2 = minor friction, 1 = cosmetic.
4. Recommendation per finding, and which are must-fix before launch (severity 3–4).
5. What worked well (so it isn't "fixed" away).
6. Hand-offs: must-fix items → `pm/raid.md` as issues; changed assumptions → `pm/context.md` or the spec; update `pm/board.md`.

## Quality bar

- No task scenario contains a label, button name or menu path from the UI.
- Every finding cites which participants and has at least one verbatim quote or observed behavior.
- Never invent participant data; if sessions haven't happened, the results file does not exist yet.
