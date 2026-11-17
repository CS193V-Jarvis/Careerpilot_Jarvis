# User testing notes

One Markdown file per frontend feature, holding the notes from every user testing session on that feature.

## Adding notes

1. Copy [`_TEMPLATE.md`](_TEMPLATE.md) and name the copy after the feature, in lowercase with dashes. For example: `home-dashboard.md`, `ai-assistant.md`, `discover.md`, `profile.md`, `resume.md`, `interview-prep.md`, `jobs.md`, `accounts-sign-in.md`.
2. Add one section per tester (**P1**, **P2**…). When more testers try the same feature, add their sections to the same file rather than starting a new one.
3. Write only what the notes record. If something wasn't recorded, write *Not recorded*, and keep the original notes word for word at the end of the file.
4. Turn anything that needs fixing into a GitHub issue, and link it under **Related GitHub issues**. Mark a recommended change as done only once it's actually in the app.

## Privacy

- Call testers **P1, P2, P3…** Don't write down their names, emails, phone numbers or anything else that identifies them.
- Quote what testers say, but leave out personal details they mention about themselves.
- Ask before taking screenshots or recordings, and don't commit recordings to the repo.

## Severity scale

Rate each finding with Nielsen's severity scale:

| Rating | Meaning |
| --- | --- |
| 0 | Not a usability problem |
| 1 | Cosmetic: fix if there's time |
| 2 | Minor: low priority |
| 3 | Major: important to fix |
| 4 | Catastrophe: fix before release |
