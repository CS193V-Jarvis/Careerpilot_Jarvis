# Profile: user testing notes

**Feature:** The Profile tab.
**Source:** P1: external user interview notes ("Untitled document-139.pdf") and the interviewer's session details (date, device and tasks), organized by feature. P2: interviewer's notes (Emelina), told to Claude Code and written up on 2026-11-17.

## Testers

| Tester | Date and time | Device |
| --- | --- | --- |
| P1 | Monday, November 16, 2026, 9:40 PM | iPhone 18 simulator |
| P2 | *Not recorded* (2026-11-17) | *Not recorded* (a build with the per-card editors, #65) |

Testers' names aren't included, for privacy.

## P1

### Task given to the tester

Fill out your profile section.

### Completed?

**Yes.** P1 finished filling out the profile, and it saved.

### Navigation path

1. Opened the Profile section.
2. Tried tapping the "Nothing here yet" text under the applications section.
3. Tapped strengths, which brought up the whole edit form.

The notes don't record the order of steps 2 and 3.

### Mistakes, hesitation and backtracking

- **First impression:** "this is kind of over whelming".
- **Empty state mistaken for a text box:** "For the nothing here yet under your applications, tried clicking on it, looked like an input text box to her."

### Exit interview feedback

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

## P2

### Task given to the tester

Complete setting up your profile.

### Completed?

**Yes.** Her only hesitation was wanting to pick two start terms.

### Navigation path

1. Tapped the **edit (pencil) icon** next to her name.
2. Tapped the goal idea **"Land a summer internship"**.
3. Went back in to **add a headline**.
4. Picked **roles, industries and locations**, using **Add your own** when something wasn't listed.
5. Picked **when she wanted to start**.
6. Added her **skills, strengths, and what she wants from her next role**.
7. Tried out **Appearance**.

### Mistakes, hesitation and backtracking

- Wanted to pick **both Summer 2027 and Spring 2027** as start terms; the app only allows one.

### Exit interview feedback

- No other feedback; the interface for this feature was **intuitive**.
- Thought **Appearance** was **quite cool**.

### What worked

- The per-card editors and tap-to-pick chips: she filled in every card without help and used Add your own. (Talia's P1 asked for exactly this: bubbles instead of comma-separated text, and an editor per section; #65 added them.)

### Usability problems identified

| # | Problem | Evidence from the notes | Severity (0–4) |
| --- | --- | --- | --- |
| 1 | Only one start term can be picked | "She expressed that she wished she could pick both Summer 2027 and Spring 2027" | *Not rated* |

### Recommended changes

| # | Change | Suggested by | Status |
| --- | --- | --- | --- |
| 1 | Let people pick more than one start term, and use them all in Jobs | Tester (P2) | Not started (#114) |

### Related GitHub issues

- **#114** Let people pick more than one start term
- **#63 (closed)** Make the Career Profile quick to fill in: the tap-to-pick chips and per-card editors P2 used, which address Talia's P1 problems 3 and 4.

## Original notes

**P1:**

> Then went to profile section:
> said "this is kind of over whelming
> - For the nothing here yet under your applications, tried clicking on it, looked like an input text box to her.
> - Wishes that once you type in a location, or role or industry or for strengths, it would just appear as a bubble, so i dont have type out each thing with a comma, and keeps it looking more orgnaized." Like i want this to happen while im typing instead of showing up after to know i entered it right. Same with strengths, and most input on the discover page."
> - "Also when i click on strengths dont like how whole form comes up ,it should just be strengihts input, not like roles, industries, and everything."

**P2** (Emelina):

> I also had  a user test where i told the user to complete setting up their profile. She first clicked the edit icon to the right of her name. and then clicked a goal of landing a summer internship. she then went back to add a headline. She then picked the roles, industries, and locations she wanted, using the add feature when it was not listed. She then clicked when she wanted to start. She expressed that she wished she could pick both Summer 2027 and Spring 2027. She as=lso added her skills, and strengths, and what she wanted from her next role. The app only allowed her to pick one. She also played around with the appearance and thought it was quite cool. In her exit interview she  said she did not have any feedback but that the interface for this feature was intuitive. She did not run into any hesitations except for when she wanted to apply to both sprinf and summer 2027 roles.
