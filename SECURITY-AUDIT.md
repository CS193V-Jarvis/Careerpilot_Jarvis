# Security audit

**Date:** December 1, 2026. This is the final audit, run on the code we're submitting. Earlier audits were on November 17 and earlier on December 1.

**Updated later on December 1:** crisis safety is fixed (#219, #256, #227, in aba5f1e), and production now runs current server code with the job refresh working again (#255, so #220 is live). The tables below show this. Nothing merged since adds a new risk: the resume review fields (#265) are saved encrypted like everything else, and removing the "Use Strong Password" suggestion (#274) leaves the strength and breached-password checks in place.

**Scope:** the whole repository, as on `main` plus the two open pull requests that finish it (#251 README, #253 remove the demo account):
- the iPhone app (`ios/`)
- the `agent`, `jobs`, `userdata` and `authreturn` Neon Functions and `server/shared/`
- the deploy setup (`neon.ts`, `package.json`)
- the website prototype (`jarvis-prototype.html`)
- the GitHub setup (`.github/`, git hooks, `.gitleaks.toml`, `.claude/settings.json`)

We also made read-only requests to the live production servers, to check what's actually deployed.

**Done by:** Claude (Claude Code), asked by the team. It ran the automated checks, then three separate read-throughs: app sign-in, storage and encryption; server functions and deployment; AI and privacy. Every finding was re-checked against the code before its issue was filed, and every earlier finding was re-checked too. Each issue is assigned to the person who owns that part of the code.

## Summary

The foundations are solid:
- **No secrets** in the code or its 309 commits.
- **No vulnerable packages** in anything we ship.
- **The servers are locked down:** each user can only reach their own data, every query is parameterised, and web search can't carry the student's data out.
- **Links from outside data are always checked**, and the AI can't change data without a tap.

Since the last audit, the team removed three whole risks:
- the shared demo account that anyone could take over (#79, in #253)
- Google sign-in on Neon's shared keys (#236)
- email-code sign-in and the data passcodes it needed (#240, #242)

The phone also no longer trusts the server's copy blindly (#221), and one account can't use up the shared AI limit (#220, now deployed). Crisis messages no longer reach a model, from "Help me answer" or with the next question (#219, #256).

**What still needs doing, most important first:**
1. **A failed first sync can overwrite an account's data (#254).**
2. **Account deletion in the app (#83)**, which Apple requires, and **email verification at sign-up (#80)**.
3. **Check that production has the crisis fix's server half.** `server/agent/src/safety.ts` changed in aba5f1e. Production runs code at least as new as #234, but a request without sign-in can't show whether it has this change. If it was deployed before aba5f1e was merged, run `npm run prod:deploy` from `main` again.

### New findings in this audit

| # | Finding | Severity | Issue | Owner |
|---|---|---|---|---|
| 1 | A failed first sync lets a near-empty copy overwrite the account's data | Medium | [#254](https://github.com/CS193V-Jarvis/Jarvis/issues/254) | alexb4579 |
| 2 | Production isn't running `main`'s server code (so #220 isn't live), and its job refresh has stopped. **Now fixed in production** | Medium | [#255](https://github.com/CS193V-Jarvis/Jarvis/issues/255) | estherchols |
| 3 | Crisis messages are sent to the AI with the next question. **Now fixed** (aba5f1e) | Medium | [#256](https://github.com/CS193V-Jarvis/Jarvis/issues/256) | estherchols |
| 4 | Leftover demo, passcode and email-code text; the production test still uses the old demo login | Low | [#257](https://github.com/CS193V-Jarvis/Jarvis/issues/257) | emelinafry |
| 5 | A data key that fails to save makes a silent sign-in loop | Low | [#258](https://github.com/CS193V-Jarvis/Jarvis/issues/258) | alexb4579 |
| 6 | The web prototype's AI tools change data without a tap | Low | [#259](https://github.com/CS193V-Jarvis/Jarvis/issues/259) | estherchols |
| 7 | The consent screen doesn't list everything the assistant sends, and the name is only removed from one line | Low | [#260](https://github.com/CS193V-Jarvis/Jarvis/issues/260) | alexb4579 |
| 8 | `npm audit`: a critical `cross-spawn` advisory in dev tooling (Windows only, not shipped) | Low | [#261](https://github.com/CS193V-Jarvis/Jarvis/issues/261) | Taliabesikof |

### Earlier findings, re-checked

| Issue | Finding | Severity | Status now | Owner |
|---|---|---|---|---|
| [#79](https://github.com/CS193V-Jarvis/Jarvis/issues/79) | The shared demo account can be taken over | High | **Fixed** by #253 (no demo account or password in the app). Delete `test@example.com` from any Neon Auth that still has it | alexb4579 |
| [#80](https://github.com/CS193V-Jarvis/Jarvis/issues/80) | Sign-up without email verification | High | Open: sign-up goes straight in, with no code step | alexb4579 |
| [#81](https://github.com/CS193V-Jarvis/Jarvis/issues/81) | Unchecked links from outside data | High | **Fixed:** `safeWebLink` everywhere | emelinafry |
| #82 | No rate limits | Medium | **Fixed** (closed) | alexb4579 |
| [#83](https://github.com/CS193V-Jarvis/Jarvis/issues/83) | No way to delete your account | High | Open: the server's `DELETE /data` exists, but there's no button, and the Neon Auth user isn't deleted | alexb4579 |
| [#84](https://github.com/CS193V-Jarvis/Jarvis/issues/84) | Sessions survive a password reset | High | **Fixed in the app:** password reset (#62) signs out every other session (`revoke-other-sessions`). Neon Auth's `revoke_sessions_on_password_reset` is still off; turning it on is a second layer | alexb4579 |
| [#85](https://github.com/CS193V-Jarvis/Jarvis/issues/85) | Unused sign-in features switched on | Medium | Mostly fixed in the app (#237, #241). Google and email codes may still be on in Neon Auth | alexb4579 |
| [#86](https://github.com/CS193V-Jarvis/Jarvis/issues/86) | Unescaped text in the prototype | Medium | **Fixed:** everything goes through `esc()`, with a test | estherchols |
| [#87](https://github.com/CS193V-Jarvis/Jarvis/issues/87) | GitHub Actions not pinned to exact versions | Medium | **Fixed:** every action pinned to a commit, Dependabot keeps them updated | Taliabesikof |
| [#88](https://github.com/CS193V-Jarvis/Jarvis/issues/88) | Trust in outside job data | Medium | Partly fixed (cleaned text, https links). Boards found in public lists are added for good | emelinafry |
| [#89](https://github.com/CS193V-Jarvis/Jarvis/issues/89) | Debug logging in release builds | Medium | Open: 7 unguarded `print` calls | emelinafry |
| [#140](https://github.com/CS193V-Jarvis/Jarvis/issues/140) | 11 readable saved copies from before encryption | High | Partly mitigated: the app ignores them (#233) and production moved. They're still in the **old** project's database | alexb4579 |
| [#219](https://github.com/CS193V-Jarvis/Jarvis/issues/219) | "Help me answer" skips the crisis check and breaks the hotline numbers | High | **Fixed** (aba5f1e, closed): the reply box is checked before any AI, and the server's crisis reply is shown word for word | estherchols |
| [#220](https://github.com/CS193V-Jarvis/Jarvis/issues/220) | One or two accounts can use up the shared AI cap | Medium | **Fixed** (#234) and deployed: production returns 404 for a made-up task | alexb4579 |
| [#221](https://github.com/CS193V-Jarvis/Jarvis/issues/221) | The phone accepts unencrypted or rolled-back copies | Medium | **Fixed** (#233) | alexb4579 |
| [#222](https://github.com/CS193V-Jarvis/Jarvis/issues/222) | The AI docs understate what's sent | Medium | Open: the docs still call the coach and contacts phone-only, and still describe recording | estherchols |
| [#223](https://github.com/CS193V-Jarvis/Jarvis/issues/223) | The readable save file is in backups | Low | Open | emelinafry |
| [#224](https://github.com/CS193V-Jarvis/Jarvis/issues/224) | 6-character data passcode; Google challenge cookie | Low | **No longer applies:** passcodes and Google sign-in were removed | alexb4579 |
| [#225](https://github.com/CS193V-Jarvis/Jarvis/issues/225) | Token checks don't require audience, expiry or algorithm | Low | Open | Taliabesikof |
| [#226](https://github.com/CS193V-Jarvis/Jarvis/issues/226) | Server request handling | Low | Mostly open: SDK error text is now hidden | emelinafry |
| [#227](https://github.com/CS193V-Jarvis/Jarvis/issues/227) | AI defence gaps (uncleaned coach text, fences, crisis check bypass) | Low | **Fixed** (aba5f1e, closed): split and digit spellings are caught, with 8 new eval cases; coach text is cleaned; every prompt fence is escaped | estherchols |
| [#228](https://github.com/CS193V-Jarvis/Jarvis/issues/228) | Cloud AI consent stays on after sign-out | Low | Open | Taliabesikof |
| [#229](https://github.com/CS193V-Jarvis/Jarvis/issues/229) | Names, emails and phone numbers left in coffee-chat notes | Low | Open | emelinafry |
| [#230](https://github.com/CS193V-Jarvis/Jarvis/issues/230) | ENCRYPTION.md doesn't match the code | Low | Partly open: it still says the key isn't in the Keychain | alexb4579 |

Each of these issues has a comment with its status and evidence from this audit. These are fixed or no longer apply, and can be closed by their owners: #81, #86, #220, #221, #224 and #255. (#219, #227 and #256 are already closed.)

## How it was checked

| Check | Result |
|---|---|
| Secrets in the code and every commit (`gitleaks detect`, 309 commits) | None found |
| Secret files tracked by git | None (only `.env.example`, which has names and no values) |
| Known-vulnerable npm packages, shipped code (`npm audit --omit=dev`) | 0 |
| Known-vulnerable npm packages, including dev tools (`npm audit`) | 1 critical, in dev tooling only: new finding 8 |
| What production is running (read-only requests to the live agent, jobs and authreturn functions) | Older than `main`: new finding 2. Re-checked later on December 1: current, and the job refresh is running |
| Read-through of the app's sign-in, sessions, encryption, saving, links and logging | New findings 1, 4 and 5; #79, #81, #83, #89, #221, #223, #224, #228 and #230 |
| Read-through of the four Neon Functions, `server/shared/`, the deploy setup and tests | New findings 2 and 4; #80, #83, #87, #88, #220, #225 and #226 |
| Read-through of the AI features: every `CloudAI` request body compared with the consent screen, crisis checks, prompt fences, output cleaning, AI actions and the prototype | New findings 3, 6 and 7; #86, #219, #222, #227 and #229 |
| GitHub workflow permissions, git hooks, `.gitleaks.toml`, `.claude/settings.json` | Fine, except #87 |

## New findings

### 1. A failed first sync can overwrite the account's data · Medium · [#254](https://github.com/CS193V-Jarvis/Jarvis/issues/254)
On a new phone or after a reinstall, the app waits for the account's copy only while the status is `.checking`. If that first request fails (offline, a server error, or a copy that won't decrypt), setup opens. The first change then uploads a near-empty copy with a newer time, and the server keeps it, because the newer save wins. The other phones then download it too.

**Fix:** don't upload until the account's copy has been loaded once. Show "Couldn't reach your account. Try again" during setup, and never upload over a copy that won't decrypt.

### 2. Production isn't running `main`'s server code · Medium · [#255](https://github.com/CS193V-Jarvis/Jarvis/issues/255)
**Status: fixed in production.** The made-up task now returns 404, and the jobs data was refreshed at 18:25 UTC on December 1 from 65 boards.

The production agent answers a made-up task with 401, but `main` answers 404 before checking sign-in. So the agent there is older than #234, and the #220 fix isn't live. Production's jobs data was last refreshed about a day ago, from 59 boards, although `neon.ts` refreshes every 2 hours from many more. That's why #248 sees no healthcare roles.

**Fix:** run `npm run prod:deploy` from `main`. Then check that the made-up task returns 404, and that the refresh trigger is delivering.

### 3. Crisis messages are sent with the next question · Medium · [#256](https://github.com/CS193V-Jarvis/Jarvis/issues/256)
**Status: fixed** (aba5f1e). Crisis turns are left out of the history and saved chats, older saved chats drop them, and the server checks every turn. The prototype does the same.

The assistant shows the fixed crisis reply without calling the model. But the crisis message stays in the chat history, and the whole history is sent with the student's next question. The server only checks the last message. Saved chats and the web prototype do the same.

**Fix:** leave crisis turns out of the history and saved chats, and check every user turn on the server.

### 4. Leftover demo, passcode and email-code text · Low · [#257](https://github.com/CS193V-Jarvis/Jarvis/issues/257)
Profile can still say "The demo account is saved on this phone only", and Ways to sign in can still show "Codes sent to your email". Some comments still point to removed code. `neon.ts` names the old production project. The production test signs in with the old public demo password.

**Fix:** remove that text, correct the comments and the test, and delete `test@example.com` wherever it still exists.

### 5. Silent sign-in loop if the data key can't be saved · Low · [#258](https://github.com/CS193V-Jarvis/Jarvis/issues/258)
If making the key or saving it to the Keychain fails, sign-in still finishes. The app then has no key, so it signs out again, every time, with no reason given.

**Fix:** check the Keychain result, and fail sign-in with a clear message.

### 6. The prototype's AI tools change data without a tap · Low · [#259](https://github.com/CS193V-Jarvis/Jarvis/issues/259)
When the prototype runs as a claude.ai Artifact, the model's tools write straight to the demo data. Only the prompt asks it to confirm first. It's demo data only, but it goes against the app's rule that nothing happens until the student taps.

**Fix:** have the tools propose a change and show a Confirm button.

### 7. The consent screen leaves out some of what the assistant sends · Low · [#260](https://github.com/CS193V-Jarvis/Jarvis/issues/260)
The assistant also sends:
- the next calendar block's title
- weekly counts
- practice counts
- the earlier chat

"Your name is removed first" is only true for the `Name:` line. A name typed anywhere else is sent.

**Fix:** list these on the consent screen, and remove the name everywhere it's sent, or reword the screen.

### 8. Critical advisory in a dev tool · Low · [#261](https://github.com/CS193V-Jarvis/Jarvis/issues/261)
`cross-spawn` 7.0.0–7.0.6 (GHSA-ghv9-86vm-4v8m) comes in through eslint, and only affects Windows. Nothing we ship includes it.

**Fix:** run `npm audit fix` and re-run the tests.

## What's done well
- **Secrets:**
  - None in the code or history.
  - Gitleaks runs on every commit, every push and in GitHub's checks.
  - There are no production secrets on laptops: `prod:deploy` uses `--no-env-pull`, and the Anthropic key is only set on Neon.
  - Coding agents can't read `.env` files or run Neon commands (`.claude/settings.json`).
- **Only your own data:**
  - `userdata` takes the account id only from the verified token.
  - Every query uses `user_id = $1` with parameters.
  - Rate-limit keys come from the token, never from the request.
- **Encryption:**
  - Your data is encrypted on the phone with AES-256-GCM.
  - The key is made from your password: PBKDF2-SHA256, 600,000 rounds, salted per account.
  - The key is kept in the Keychain, on this device only.
  - The server only accepts the encrypted shape. The phone ignores anything unencrypted, and an old copy can't come back as new (#233).
  - Sign-in is password only, so every account has a key.
- **Sessions:**
  - The session cookie is in the Keychain.
  - Requests use an ephemeral `URLSession` with no cookie jar.
  - The password is never stored.
  - Real names are kept off Neon Auth.
  - Everything is cleared on sign-out.
- **Server hardening:**
  - Every endpoint except the health checks needs sign-in.
  - There are per-account and shared limits, with unknown AI tasks refused first (#234).
  - Every field has a size limit.
  - The job refresh only accepts Neon's signed trigger.
  - Job board names are restricted, so there's no request forgery.
  - `authreturn` forwards only safe characters to a fixed address.
  - No CORS headers are set.
- **Links:** https only, everywhere outside data is opened (`safeWebLink`). AI text is never shown as tappable links.
- **AI:**
  - Nothing is sent while the cloud AI is off.
  - Web search is only used for interview prep. It sends only company, role and round, to a fixed list of sites, and the links are re-checked.
  - Outside text is marked as data in the prompts.
  - Answers are cleaned of links.
  - AI suggestions always need a tap and can be undone.
  - Memory is never sent.
- **Less to protect:** the team removed the demo account, Google and email-code sign-in and data passcodes, so those risks are gone completely. (The microphone was removed too, then brought back for the interview coach, mock interview and debriefs. Speech becomes text on the phone and the audio is never saved.)

## Re-running the checks
```
gitleaks detect --no-banner --redact        # secrets in the whole history
npm audit --omit=dev && npm audit           # known-vulnerable packages
npm run limits:test && npm run agent:test   # rate limits and the agent's answer checks
curl -s -o /dev/null -w '%{http_code}\n' -X POST https://br-red-recipe-beau1w1u-agent.compute.c-9.us-east-2.aws.neon.tech/ai/not_a_task
                                            # 404 = production runs current code; 401 = it doesn't (#255)
```
