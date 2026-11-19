# Security audit

**Date:** November 17, 2026 · **Scope:** the whole repository: the iPhone app (`ios/`), the `jobs` and `userdata` Neon Functions (`server/`), Neon Auth and the Jarvis-Dev database, the website prototype (`jarvis-prototype.html`), and the GitHub setup (`.github/`, git hooks) · **Done by:** Claude (Claude Code), asked by the team, with automated checks plus a read-through of the code and the live Neon Auth settings.

## Summary

No secrets are in the code or its history, no dependency has a known vulnerability, and the server functions check who you are and only let you reach your own data. The main risks are about **accounts**: a shared demo login anyone can take over, sign-up without email verification, no way to delete an account, and no rate limits. Each finding is a GitHub issue assigned to the person who owns that part.

| # | Finding | Severity | Issue | Owner |
|---|---|---|---|---|
| 1 | The shared demo account can be taken over | **High** | [#79](https://github.com/CS193V-Jarvis/Jarvis/issues/79) | alexb4579 |
| 2 | Anyone can sign up with an email they don't own; sign-up reveals which emails have accounts | Medium | [#80](https://github.com/CS193V-Jarvis/Jarvis/issues/80) | alexb4579 |
| 3 | Job and event links from outside data are opened without checking them | Medium | [#81](https://github.com/CS193V-Jarvis/Jarvis/issues/81) | emelinafry |
| 4 | No rate limits on the Neon Functions; open sign-up can be abused | Medium | [#82](https://github.com/CS193V-Jarvis/Jarvis/issues/82) | alexb4579 |
| 5 | Users can't delete their account or saved data | Medium | [#83](https://github.com/CS193V-Jarvis/Jarvis/issues/83) | alexb4579 |
| 6 | Sessions aren't ended when a password is reset | Low | [#84](https://github.com/CS193V-Jarvis/Jarvis/issues/84) | alexb4579 |
| 7 | Unused sign-in features are switched on | Low | [#85](https://github.com/CS193V-Jarvis/Jarvis/issues/85) | alexb4579 |
| 8 | The website prototype puts some typed text into the page without escaping it | Low | [#86](https://github.com/CS193V-Jarvis/Jarvis/issues/86) | estherchols |
| 9 | GitHub Actions aren't pinned to exact versions | Low | [#87](https://github.com/CS193V-Jarvis/Jarvis/issues/87) | Taliabesikof |
| 10 | The jobs function trusts outside job data | Low | [#88](https://github.com/CS193V-Jarvis/Jarvis/issues/88) | emelinafry |
| 11 | Debug logging in release builds | Low | [#89](https://github.com/CS193V-Jarvis/Jarvis/issues/89) | emelinafry |

## How it was checked

| Check | Result |
|---|---|
| Secrets in the code and every commit (`gitleaks detect`, 138 commits) | None found |
| Gitleaks hooks on commit and push (`.githooks/`, `core.hooksPath`) and in GitHub's checks | In place |
| Known-vulnerable npm packages (`npm audit`) | 0 |
| Secret files kept out of git (`.env.*` except `.env.example`, `.neon`) | Ignored by `.gitignore` |
| Production database password on laptops | None since 2026-11-19: production deploys need no secrets file, and checks use a read-only login (`career_pilot_readonly`) |
| Neon Auth settings (read live from the `production` branch) | See findings 2, 6, 7 |
| Read-through of the app's sign-in, storage, networking and link handling | See findings 1, 3, 11 |
| Read-through of both Neon Functions (auth, queries, input handling) | See findings 4, 5, 10 |
| Read-through of the prototype's HTML rendering | See finding 8 |
| GitHub workflow permissions and actions | See finding 9 |

## Findings

### 1. The shared demo account can be taken over · High · [#79](https://github.com/CS193V-Jarvis/Jarvis/issues/79)
The demo login (`test@example.com` / `test1234`) is shown on the sign-in screen, written in `Auth.swift` and in the README. Anyone with the app can sign in, and since they know the password they can change it, change the email or delete the account through Neon Auth, locking the team and graders out of the demo. They also get a signed-in token for the team's functions.
**Fix:** run the demo without a real account (load the sample data on the phone), or block password, email and delete changes for the demo user and stop shipping its password.

### 2. Sign-up without email verification · Medium · [#80](https://github.com/CS193V-Jarvis/Jarvis/issues/80)
Neon Auth has `verify_email_on_sign_up: false`, so accounts can be made with other people's emails, and "There's already an account with that email" tells anyone which emails are registered.
**Fix:** turn on OTP email verification and add the code step to sign-up; soften the "already exists" message; use our own email sender before launch.

### 3. Unchecked links from outside data · Medium · [#81](https://github.com/CS193V-Jarvis/Jarvis/issues/81)
Job links come from Greenhouse, Lever, Workday and the public Simplify lists, and the app opens them with `Link(destination:)` without checking the address. A bad entry could open `tel:`, `sms:`, another app or a plain `http` page.
**Fix:** keep only `https://` links in the `jobs` function, and only show Apply / Open posting / Open on Stanford Events for `https` links in the app.

### 4. No rate limits · Medium · [#82](https://github.com/CS193V-Jarvis/Jarvis/issues/82)
Both functions are public and have no rate limits. With open, unverified sign-up, a script could make many accounts, store 512 KB each in `user_data`, and hammer `GET /roles` (large answers).
**Fix:** per-account limits returning 429 on `/roles` and `/data`; email verification; watch the function logs.

### 5. No account deletion · Medium · [#83](https://github.com/CS193V-Jarvis/Jarvis/issues/83)
The Neon Auth user and the `user_data` row stay forever. Apple requires in-app account deletion for apps with sign-up (App Store Review Guideline 5.1.1(v)).
**Fix:** a **Delete account** button on Profile that calls a new `DELETE /data` and deletes the Neon Auth user.

### 6. Sessions survive a password reset · Low · [#84](https://github.com/CS193V-Jarvis/Jarvis/issues/84)
`revoke_sessions_on_password_reset: false`.
**Fix:** turn it on when password reset (#62) is built.

### 7. Unused sign-in features · Low · [#85](https://github.com/CS193V-Jarvis/Jarvis/issues/85)
Google sign-in (Neon's shared development credentials) and the Organization plugin are on, but the app doesn't use them.
**Fix:** turn them off until needed.

### 8. Unescaped text in the website prototype · Low · [#86](https://github.com/CS193V-Jarvis/Jarvis/issues/86)
Most text goes through `esc()`, but a few templates insert typed or AI-provided text straight into `innerHTML` (for example a company name in the follow-up list, around line 616).
**Fix:** escape every user- or AI-provided value, and add a browser test with HTML in a company name.

### 9. Unpinned GitHub Actions · Low · [#87](https://github.com/CS193V-Jarvis/Jarvis/issues/87)
Actions are used by tag (`@v4`), which can be moved.
**Fix:** pin to commit SHAs and turn on Dependabot for Actions. (Workflow permissions are already read-only.)

### 10. Trust in outside job data · Low · [#88](https://github.com/CS193V-Jarvis/Jarvis/issues/88)
Anyone who can edit the public lists could add spammy postings, and the Workday search isn't an official API.
**Fix:** https-only links (finding 3), drop spam-looking postings, check Workday's terms before launch.

### 11. Debug logging · Low · [#89](https://github.com/CS193V-Jarvis/Jarvis/issues/89)
`print` calls log Apple Intelligence errors. No tokens or personal data today.
**Fix:** wrap in `#if DEBUG` or use `Logger` with private values.

## What's already done well
- **Secrets:** none in the code or history; Gitleaks runs on every commit, every push and in GitHub's checks; production's database password is no longer on any laptop (since 2026-11-19: deploys need no secrets file and checks use the read-only `career_pilot_readonly` login); only development's connection string is kept locally, in the ignored `.env.development`.
- **Sign-in storage:** the session cookie is kept in the Keychain with `AfterFirstUnlockThisDeviceOnly` (not backed up to other devices), and the app's own cookie storage is off.
- **Server auth:** both functions verify a Neon Auth token (JWKS, issuer) before doing anything; `/refresh` only accepts Neon's scheduled trigger.
- **Only your own data:** `userdata` takes the account id from the verified token, never from the request, so nobody can read or change someone else's data; an older save can't overwrite a newer one.
- **Input handling:** every SQL query uses parameters (no string building); `/roles` only accepts known interest areas; saves over 512 KB are refused; board names are limited to safe characters before going into URLs.
- **Privacy by design:** the "near me" city never leaves the phone (distances are worked out on the device); the shared demo account isn't saved to the server.
- **Network:** everything uses HTTPS.
- **AI:** Apple Intelligence runs on the phone; Home's suggestions can only point to actions the app worked out itself (the model picks by number, and the app checks it), so injected text in event or job data can't invent buttons; a crisis-safety check runs before any chat message reaches the model.

## Re-running the checks
```
gitleaks detect --no-banner --redact     # secrets in the whole history
npm audit                                # known-vulnerable packages
npm run contrast                         # (accessibility) text contrast in the iPhone app
```
The Neon Auth settings can be read with the Neon MCP `get_neon_auth_config` tool or in the Neon Console.
