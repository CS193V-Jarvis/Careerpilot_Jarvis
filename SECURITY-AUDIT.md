# Security audit

**Date:** December 1, 2026 (second audit; the first was November 17) · **Scope:** the whole repository as it will be once the open feature branches are merged: the iPhone app (`ios/`), the `agent`, `jobs`, `userdata` and `authreturn` Neon Functions and `server/shared/`, the website prototype (`jarvis-prototype.html`) and the GitHub setup (`.github/`, git hooks). The code was read on a copy of `integrate/esther-ai-agents` with the 12 open feature branches merged in. · **Done by:** Claude (Claude Code), asked by the team. Automated checks were run, then three separate read-throughs of the code (app sign-in and storage; server functions; AI and privacy). Every finding below was re-checked against the code before its issue was filed.

## Summary

The basics still hold. No secrets are in the code or its 370 commits, no npm package has a known vulnerability, every server query is parameterised, each user can only reach their own data, and links from outside data are now checked before they're opened.

Since November 17 the app has added the cloud AI agent, encrypted account copies and Google and email-code sign-in, and most of the new findings come from those. The most serious is a **crisis-safety gap**: "Help me answer" in the Interview practice sends crisis text to a model, and the phone then turns the hotline numbers in the safe reply into placeholders.

The other main themes:
- the phone trusts the server more than the encryption design means it to (#221)
- the shared AI cap can be used up by one or two accounts (#220)
- the team's AI docs say less data leaves the phone than really does (#222)

The in-app consent screen is accurate.

Each finding is a GitHub issue assigned to the person who owns that part of the code.

### New findings

| # | Finding | Severity | Issue | Owner |
|---|---|---|---|---|
| 1 | "Help me answer" skips the crisis check, and the phone breaks the hotline numbers in the reply | **High** | [#219](https://github.com/CS193V-Jarvis/Jarvis/issues/219) | estherchols |
| 2 | One or two accounts can use up the shared daily AI cap for everyone | Medium | [#220](https://github.com/CS193V-Jarvis/Jarvis/issues/220) | alexb4579 |
| 3 | The phone accepts unencrypted or rolled-back copies from the server | Medium | [#221](https://github.com/CS193V-Jarvis/Jarvis/issues/221) | alexb4579 |
| 4 | AI-CONSENT.md and AI-SAFETY.md say the coach and coffee-chat notes stay on the phone, but they're sent | Medium | [#222](https://github.com/CS193V-Jarvis/Jarvis/issues/222) | estherchols |
| 5 | The readable save file goes into iCloud and computer backups | Low | [#223](https://github.com/CS193V-Jarvis/Jarvis/issues/223) | emelinafry |
| 6 | 6-character data passcode; Google sign-in carries on without its challenge cookie | Low | [#224](https://github.com/CS193V-Jarvis/Jarvis/issues/224) | alexb4579 |
| 7 | Sign-in token checks don't require audience, expiry or algorithm | Low | [#225](https://github.com/CS193V-Jarvis/Jarvis/issues/225) | Taliabesikof |
| 8 | Server request handling: rows left after Delete account, error text, body size, `null` body | Low | [#226](https://github.com/CS193V-Jarvis/Jarvis/issues/226) | emelinafry |
| 9 | AI defence gaps: coach text not cleaned on the phone, unfenced on-device prompts, crisis check easy to get past | Low | [#227](https://github.com/CS193V-Jarvis/Jarvis/issues/227) | estherchols |
| 10 | Cloud AI consent stays on after sign-out, so the next account skips it | Low | [#228](https://github.com/CS193V-Jarvis/Jarvis/issues/228) | Taliabesikof |
| 11 | Coffee-chat notes sent to the Writer keep other names, emails and phone numbers | Low | [#229](https://github.com/CS193V-Jarvis/Jarvis/issues/229) | emelinafry |
| 12 | ENCRYPTION.md doesn't match the code | Low | [#230](https://github.com/CS193V-Jarvis/Jarvis/issues/230) | alexb4579 |

### Findings from November 17, re-checked

| Old # | Finding | Status now | Issue |
|---|---|---|---|
| 1 | The shared demo account can be taken over | **Still open.** The app blocks linking Google for the demo email, but nothing on the server protects the account | [#79](https://github.com/CS193V-Jarvis/Jarvis/issues/79) |
| 2 | Sign-up without email verification | Open. Email-code sign-in was added, but password sign-up still has no code step. The live Neon Auth setting wasn't re-read | [#80](https://github.com/CS193V-Jarvis/Jarvis/issues/80) |
| 3 | Unchecked outside links | **Fixed.** `safeWebLink` is used everywhere outside data is opened | [#81](https://github.com/CS193V-Jarvis/Jarvis/issues/81) |
| 4 | No rate limits | Fixed (closed). See new finding 2 for a gap in the shared caps | [#82](https://github.com/CS193V-Jarvis/Jarvis/issues/82) |
| 5 | No account deletion | Half done. The server has `DELETE /data`, but the app has no Delete account button and doesn't delete the Neon Auth user. See also new finding 8 | [#83](https://github.com/CS193V-Jarvis/Jarvis/issues/83) |
| 6 | Sessions survive a password reset | Not re-checked (it's a Neon Auth setting). The app still has no password reset | [#84](https://github.com/CS193V-Jarvis/Jarvis/issues/84) |
| 7 | Unused sign-in features | Partly outdated. Google sign-in and email codes are now used, but Google still runs on Neon's shared development keys | [#85](https://github.com/CS193V-Jarvis/Jarvis/issues/85) |
| 8 | Unescaped text in the prototype | **Fixed.** Every typed field goes through `esc()`, with a browser test | [#86](https://github.com/CS193V-Jarvis/Jarvis/issues/86) |
| 9 | Unpinned GitHub Actions | Still open | [#87](https://github.com/CS193V-Jarvis/Jarvis/issues/87) |
| 10 | Trust in outside job data | Partly fixed (https-only links, cleaned text). Trust has grown: boards found in the public list are now added permanently | [#88](https://github.com/CS193V-Jarvis/Jarvis/issues/88) |
| 11 | Debug logging in release builds | Still open: 7 unguarded `print` calls | [#89](https://github.com/CS193V-Jarvis/Jarvis/issues/89) |

The re-check is also posted as a comment on each of these issues. #81 and #86 are left for their owners to close.

## How it was checked

| Check | Result |
|---|---|
| Secrets in the code and every commit (`gitleaks detect`, 370 commits) | None found |
| Known-vulnerable npm packages (`npm audit`, with and without dev packages) | 0 |
| Secret files kept out of git (`.env*` except `.env.example`, `.neon`) | Ignored by `.gitignore`; none are tracked |
| Read-through of the app's sign-in, session, encryption, storage and link handling | New findings 3, 5, 6, 10 and 12; old 1, 3 and 11 |
| Read-through of the four Neon Functions and `server/shared/` (auth, queries, rate limits, input, errors, SSRF) | New findings 2, 7 and 8; old 4, 5 and 10 |
| Read-through of the AI features: every `CloudAI` request body compared with the consent screen, crisis checks, prompt fencing, output cleaning and AI actions | New findings 1, 4, 9 and 11 |
| Read-through of the prototype's HTML rendering | Old 8 fixed |
| GitHub workflow permissions and actions | Old 9 still open; permissions fine |

## Findings

### 1. "Help me answer" skips the crisis check · High · [#219](https://github.com/CS193V-Jarvis/Jarvis/issues/219)
In the Interview practice, `InterviewAgent.answer()` checks for crisis messages, but `draft(for:…attempt:)` doesn't. Whatever is in the reply box goes to the cloud AI, or to Apple Intelligence when the cloud AI is off.

The server catches it and returns its fixed crisis reply with `crisis: true`. But the phone's `DraftAnswerBody` ignores that field, and the reply goes through `placeholderInventedNumbers`, which replaces every number the student didn't type. So 988, 741741 and 911 become "[your number]". This breaks AI-SAFETY.md's "Crisis messages never reach any AI".

**Fix:**
- Check `CrisisSafety.isCrisis(attempt)` first.
- Decode `crisis`, and show the fixed reply without cleaning it.
- Add a test.

### 2. The shared daily AI cap can be used up · Medium · [#220](https://github.com/CS193V-Jarvis/Jarvis/issues/220)
`checkLimits` adds 1 to every counter in one insert before checking any of them. So a request refused by the account's own daily limit still counts toward `agent-all` (2,000 a day). In the agent function, counting also happens before the task name is checked.

With 60 requests an hour per account, two free accounts can turn cloud AI off for everyone for the rest of the day. The same pattern affects `roles-all` and `data-all`, and the jobs health check has one shared counter with no sign-in. Costs stay capped.

**Fix:** count the shared cap only for requests that passed the per-account limits, and reject unknown tasks first.

### 3. The phone trusts unencrypted and rolled-back copies · Medium · [#221](https://github.com/CS193V-Jarvis/Jarvis/issues/221)
`CloudSave` still falls back to reading a plain `Snapshot` ("saved before encryption"), and the encryption authenticates only the user id, not `savedAt`. Anyone who can write a `user_data` row could do either of these, and the phone would apply the result and upload it again:
- plant made-up data
- send back an older copy with a new date

**Fix:**
- Remove the plaintext fallback.
- Seal `savedAt` (and the version) into the authenticated data.
- Refuse copies older than the phone's last save.

### 4. AI docs understate what's sent · Medium · [#222](https://github.com/CS193V-Jarvis/Jarvis/issues/222)
AI-CONSENT.md and AI-SAFETY.md say the interview coach runs only on the phone and that coffee-chat contacts never reach any AI. In the code:
- `CoachSession` sends the job post, prep, stories, resume lines and answers to the cloud coach.
- The cover letter Writer sends chat notes (with names removed).

The in-app consent screen lists both correctly, but the safety analysis never looks at the cloud coach.

**Fix:** the team updates both docs and the `NotesAI.swift` comment.

### 5. Readable save file in backups · Low · [#223](https://github.com/CS193V-Jarvis/Jarvis/issues/223)
The main save file is protected on the phone (`completeFileProtectionUntilFirstUserAuthentication`) but isn't excluded from backup, unlike saved chats. A full readable copy (name, resume, contacts, notes) goes into iCloud Backup and into unencrypted computer backups.

**Fix:** exclude it from backup, or encrypt it with the Keychain key.

### 6. Short passcode; Google sign-in challenge · Low · [#224](https://github.com/CS193V-Jarvis/Jarvis/issues/224)
- The data passcode can be 6 characters (passwords need 8), which is weak against offline guessing of the encrypted copy.
- Google sign-in sends the verifier even when the challenge cookie is missing.

**Fix:** require at least 8 characters, and stop if the challenge is empty.

### 7. Token checks · Low · [#225](https://github.com/CS193V-Jarvis/Jarvis/issues/225)
All three functions call `jwtVerify(token, jwks, { issuer })`, with no audience, no required `exp` and no algorithm list.

**Fix:** one shared helper with `audience`, `algorithms` and `requiredClaims: ["exp", "sub"]`.

### 8. Server request handling · Low · [#226](https://github.com/CS193V-Jarvis/Jarvis/issues/226)
- `DELETE /data` doesn't remove `agent_usage` rows.
- The agent passes SDK error text to the app (`Couldn't reach the AI service: …`).
- Body limits are checked after the whole body is read, and in characters rather than bytes.
- `PUT /data` with `null` throws a 500.
- A `savedAt` far in the future blocks later saves.

**Fix:** handle each one as described in the issue.

### 9. AI defence gaps · Low · [#227](https://github.com/CS193V-Jarvis/Jarvis/issues/227)
The server covers each of these, but the phone-side layer described in AI-SAFETY.md is missing:
- Cloud coach text isn't passed through `AIDisplay.clean`.
- Some on-device prompts put web or job-post text inside `<<< >>>` without escaping, or outside the fence.
- `CrisisSafety.normalize` misses "s.u.i.c.i.d.e", "s-u-i-c-i-d-e" and "su1cide".

**Fix:** clean the coach fields, use `AIPrompts.fence` everywhere, widen the crisis check and add eval cases.

### 10. Consent survives sign-out · Low · [#228](https://github.com/CS193V-Jarvis/Jarvis/issues/228)
`cloudAIConsent` is one `UserDefaults` value for the whole phone, and `Auth.forget()` doesn't clear it. So the next account on a shared phone sends data to the cloud AI without agreeing.

**Fix:** clear it on sign-out, or store it per account.

### 11. Names left in coffee-chat notes · Low · [#229](https://github.com/CS193V-Jarvis/Jarvis/issues/229)
`chatNotesForWriter` removes only saved contacts' names. These still reach Claude:
- other names in the notes
- the student's own name
- emails and phone numbers typed into notes

The consent screen says "without anyone's name".

**Fix:** remove those too, or soften the wording.

### 12. ENCRYPTION.md is out of date · Low · [#230](https://github.com/CS193V-Jarvis/Jarvis/issues/230)
It says the key isn't added to the Keychain, but it is (this device only). It also says the app never accepts unencrypted data, which finding 3 shows it does.

**Fix:** the team corrects the doc after #221.

## What's done well
- **Secrets:**
  - None in the code or the history, and Gitleaks runs on every commit, every push and in GitHub's checks.
  - The Anthropic key is only in Neon (`onUndefined: "skip"`), and production deploys pull no secrets.
  - No tokens or prompts are logged.
- **Only your own data:** `userdata` takes the account id only from the verified token. Every query uses `user_id = $1` with parameters, including the batch inserts. Rate-limit keys come from the token, never from the request.
- **Encryption design:** PBKDF2-SHA256 with 600,000 rounds and a per-account salt, and AES-256-GCM with a fresh nonce on every save. The key stays in the Keychain on this device only, and the server refuses unencrypted uploads.
- **Sign-in storage:** the session cookie is kept in the Keychain (`AfterFirstUnlockThisDeviceOnly`). The app uses an ephemeral `URLSession` with no cookie jar, never stores the password, and clears everything on sign-out. The breach check sends only a 5-character hash prefix.
- **Google sign-in:** it uses `ASWebAuthenticationSession`. The app registers no URL schemes, so no other app can open it with a link. `authreturn` only forwards safe-character values to a fixed address, escaped and with `no-store`, so there's no XSS and no open redirect.
- **Links:**
  - `safeWebLink` (https only, a real host, no user or password) is used for every outside link.
  - `jobs` keeps only https links and cleans and caps all text.
  - No AI text is shown as Markdown.
  - No SSRF: board names are limited to safe characters and go into fixed API addresses, and the server never fetches job-description URLs.
- **AI:**
  - Nothing is sent when the cloud AI is off.
  - The student's name is removed before sending.
  - The web-search tool is only on for interview prep, sends only company, role and round, and uses a fixed list of allowed sites. Links it returns are re-checked.
  - Outside text is marked as data in the prompts.
  - Answers are cleaned of links on the server and in the app.
  - AI actions always need a tap and can be undone.
  - The in-app consent screen matches what's actually sent.
- **Saved chats and exports:** saved chats use `completeFileProtection` and are excluded from backup. Exported files go to a random folder in the app's private temporary folder, with escaped content and cleaned file names.
- **GitHub:** workflows have `contents: read` and run on `pull_request` (not `pull_request_target`) with no secrets. The gitleaks binary is checked by SHA-256.

## Re-running the checks
```
gitleaks detect --no-banner --redact     # secrets in the whole history
npm audit                                # known-vulnerable packages
npm run contrast                         # (accessibility) text contrast in the iPhone app
```
The Neon Auth settings (old findings 2, 6 and 7) can be read with the Neon MCP `get_neon_auth_config` tool or in the Neon Console.
