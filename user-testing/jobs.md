# Jobs: user testing notes

**Feature:** The Jobs tab: open roles, saving to the tracker, hiding roles, applying, and application stages.
**Source:** Interviewer's notes (Emelina), told to Claude Code and written up on 2026-11-17.

Write only what the notes record. If something wasn't recorded, write *Not recorded*.

## Testers

| Tester | Date | Device / build |
| --- | --- | --- |
| P1 | *Not recorded* (2026-11-17) | *Not recorded* |

The tester's name isn't included, for privacy. P1 is an undergrad.

## P1

### Task given to the tester

Add a job to your list of applications.

### Completed?

**Yes,** with no issues.

### Navigation path

1. Jobs: explored **Open roles for you**.
2. Opened a role and tapped **Save to tracker**.
3. Opened another role and tapped **Not interested, hide it**.
4. Tapped through to **apply on the company's own site**.

### Mistakes, hesitation and backtracking

- None recorded: "The user did not run into any issues doing this."

### Exit interview feedback

- The site was **very intuitive**; no other feedback on the feature.
- **Really liked** switching an application between **Saved, Applied, Interview, Offer and Closed**.
- **PhD roles** were suggested although they're an undergrad; there should be a setting so the app takes the student's **year** into account and only offers roles for their year and experience.

### What worked

- Saving, hiding and applying all without help.
- The application stages.

### Usability problems identified

| # | Problem | Evidence from the notes | Severity (0–4) |
| --- | --- | --- | --- |
| 1 | Roles for other degree levels (PhD) are shown to an undergrad | "PhD roles were suggested to them while they were only an undergrad" | *Not rated* |

Note: Jobs → See all already has a **Degree** filter that hides roles only for other degrees, but it isn't set from the profile, and P1 didn't find it.

### Recommended changes

| # | Change | Suggested by | Status |
| --- | --- | --- | --- |
| 1 | Add **Year** to the profile and use it to filter and rank roles by default | Tester (P1) | Not started (#113) |

### Related GitHub issues

- **#113** Use the student's year so PhD-only roles don't show for undergrads

## Original notes

> i also did a user test on the jobs feature. I told the user to add a job to their list of applications. The user started by exploring the open roles for you tab. They clicked on a particular job and clicked save to tracker. They then clicked on another job and clicked "Not interested, hide it." They then clicked on applying at the actual company's site. The user did not run into any issues doing this. They said the site was very intuitive and that they did have any feedback on this feature. They also said they reall liked the feature where you could switch between saved, applied, interview, offer, and closed. They did say though that PhD roles were suggested to them while they were only an undergrad and there should be a setting where the app takes into account a student's year and offers roles only related to their year and experience.
