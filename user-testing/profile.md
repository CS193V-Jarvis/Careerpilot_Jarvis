# Profile: user testing notes

**Feature:** The Profile tab.
**Source:** External user interview notes ("Untitled document-139.pdf"), organized by feature. Nothing here goes beyond those notes; anything they don't record is marked *Not recorded*.

## Testers

| Tester | Date | Device / build |
| --- | --- | --- |
| P1 | *Not recorded* | *Not recorded* |

P1 is the one tester in the notes. Their name isn't recorded.

## P1

### Task given to the tester

*Not recorded.* The notes describe what P1 did on Profile, not the task they were given.

### Completed?

*Not recorded.* The notes record P1's reactions and suggestions, not whether a task was finished.

### Navigation path

1. Came from Home (see [home-dashboard.md](home-dashboard.md)) to the Profile section.
2. Tried tapping the "Nothing here yet" text under the applications section.
3. Tapped strengths, which brought up the whole edit form.

The notes don't record the order of steps 2 and 3.

### Mistakes, hesitation and backtracking

- **First impression:** "this is kind of over whelming".
- **Empty state mistaken for a text box:** "For the nothing here yet under your applications, tried clicking on it, looked like an input text box to her."

### Exit interview feedback

*Not recorded separately.* The notes don't say whether these comments came during the tasks or after:

- "this is kind of over whelming"
- Wishes that once a location, role, industry or strength is typed, "it would just appear as a bubble, so i dont have type out each thing with a comma, and keeps it looking more orgnaized." "Like i want this to happen while im typing instead of showing up after to know i entered it right. Same with strengths, and most input on the discover page."
- "Also when i click on strengths dont like how whole form comes up ,it should just be strengihts input, not like roles, industries, and everything."

### Usability problems identified

| # | Problem | Evidence from the notes | Severity (0–4) |
| --- | --- | --- | --- |
| 1 | The Profile page feels overwhelming | "this is kind of over whelming" | *Not rated* |
| 2 | The "Nothing here yet" empty state under applications looks like a text box, so P1 tapped it | "tried clicking on it, looked like an input text box to her" | *Not rated* |
| 3 | Locations, roles, industries and strengths are typed as comma-separated text, with no confirmation while typing that each one was entered | "so i dont have type out each thing with a comma"; "to know i entered it right" | *Not rated* |
| 4 | Editing strengths opens the whole form (roles, industries and more), not just strengths | "dont like how whole form comes up ,it should just be strengihts input" | *Not rated* |

### Recommended changes

| # | Change | Suggested by | Status |
| --- | --- | --- | --- |
| 1 | Turn each location, role, industry and strength into a bubble as it's typed, instead of comma-separated text | Tester (P1) | Not started |
| 2 | Tapping strengths opens an editor for strengths only | Tester (P1) | Not started |

The notes don't include suggestions for problems 1 and 2.

### Related GitHub issues

- **#63 (closed)** "Make the Career Profile quick to fill in". It planned tap-to-pick chips for roles, industries, locations and strengths, and an editor for each section, which match recommended changes 1 and 2. The notes describe comma-separated entry and the full form, so check which build P1 tested and whether it included #63's changes.
- **None found** for the overwhelming first impression or the "Nothing here yet" empty state (searched open and closed issues on 2026-11-17).

## Original notes

> Then went to profile section:
> said "this is kind of over whelming
> - For the nothing here yet under your applications, tried clicking on it, looked like an input text box to her.
> - Wishes that once you type in a location, or role or industry or for strengths, it would just appear as a bubble, so i dont have type out each thing with a comma, and keeps it looking more orgnaized." Like i want this to happen while im typing instead of showing up after to know i entered it right. Same with strengths, and most input on the discover page."
> - "Also when i click on strengths dont like how whole form comes up ,it should just be strengihts input, not like roles, industries, and everything."
