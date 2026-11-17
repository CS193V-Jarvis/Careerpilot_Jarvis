# Home dashboard: user testing notes

**Feature:** The Home tab: greeting, "Ask Career Pilot anything", the three numbers (Applications, Interviews, Goals), Today's focus or Needs your attention, the Today card (next time block and top 3), the event card, the Demo data badge and the ⋯ menu.
**Branch / build:** `feature/careerpilot-development` @ `2ce7060`

## What we want to learn

- Do testers find **Done** and **Can't today**, and do they notice and use **Undo**?
- Do they understand that the three numbers can be tapped, and where each one goes?
- Can they add, rename and remove a top-3 task without help?
- Is **I'm stuck** clear, and are the steps it gives useful?
- Do they notice the **Demo data** badge and understand what it means?
- Does Home work with VoiceOver and with the largest text size?

## Before each session

1. Sign in with the Talia demo account (`talia.demo@example.com`).
2. **⋯ → Reset the demo**, so every tester starts with the same data: the 9:00 AM Application block and three tasks.
3. Note the device, iOS version and settings in the session section below.

## Tasks given to testers

Read each task aloud as written. Don't name or point to the buttons.

1. "How many job applications do you have going? Show me the full list."
2. "You can't get to your 9:00 block today. Put it off." Then: "Actually, you can do it after all. Change it back."
3. "Start working on your 9:00 block." Then: "Something came up. Stop the session without saying you finished."
4. "You've emailed Professor Lee. Mark that as finished."
5. "You don't need to prep interview stories today. Take it off your list." Then: "Put 'Update my LinkedIn headline' on today's list instead."
6. "Change 'Edit the Lumen Labs cover letter' to say 'Finish the Lumen Labs cover letter'."
7. "You're stuck on the cover letter. Get some help breaking it down."
8. "Ask the app how your job search is going."
9. "Is the information on this screen real? How can you tell?"
10. "Start the whole demo over from the beginning."

**Accessibility sessions:** repeat tasks 2, 4, 5 and 7 with VoiceOver on (real iPhone only), then again with the text size at its largest (Settings → Accessibility → Display & Text Size → Larger Text).

## Session P1

- **Date:** YYYY-MM-DD
- **Device:** [iPhone model or simulator] · iOS [version]
- **Settings:** [Text size, light or dark mode, VoiceOver or other assistive tech, if any]
- **Account:** Talia demo account

| Task | Completed? | Time | Where they hesitated or went wrong | What they said |
| --- | --- | --- | --- | --- |
| 1. Applications list | Yes / With help / No | | | |
| 2. Can't today, then Undo | | | | |
| 3. Start, then stop without finishing | | | | |
| 4. Mark a task finished | | | | |
| 5. Remove a task, then add one | | | | |
| 6. Rename a task | | | | |
| 7. I'm stuck | | | | |
| 8. Ask the assistant | | | | |
| 9. Is the data real? | | | | |
| 10. Reset the demo | | | | |

**Other observations:**

-

## Findings

| # | Finding | Sessions | Severity (0–4) | Nielsen heuristic / WCAG criterion | Issue |
| --- | --- | --- | --- | --- | --- |
| 1 | | P1 | | | #… |

## Changes made after testing

- [What changed, with the commit or PR]
