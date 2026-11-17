# User testing notes

One Markdown file per frontend feature, holding the notes from every user testing session on that feature.

## Adding notes

1. Copy [`_TEMPLATE.md`](_TEMPLATE.md) and name the copy after the feature, in lowercase with dashes. For example: `home-dashboard.md`, `ai-assistant.md`, `discover.md`, `profile.md`, `resume.md`, `interview-prep.md`, `jobs.md`, `accounts-sign-in.md`.
2. Add one **Session** section per tester. When you test the same feature again later, add a new session to the same file rather than starting a new file.
3. Turn anything that needs fixing into a GitHub issue, and link it in the file's **Findings** table.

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
