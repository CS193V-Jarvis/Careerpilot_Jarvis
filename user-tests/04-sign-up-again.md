# User test 4: Create an account (second tester)

**Feature:** sign-up and onboarding
**Tester:** _(fill in: first name or "Tester D", not in CS 193V)_
**Date:** _(fill in)_ · **Device:** _(fill in: the same simulator as an earlier test)_ · **Run by:** Emelina

## Task given
> Make an account.

## What happened
| Step | What the tester did | Problem? |
|---|---|---|
| 1 | Started creating an account, typing **gibberish for the email** | |
| 2 | Couldn't continue: the **Create account** button stayed grey, and the only hint was **"At least 8 characters"** under the password, so they thought the **password was too short** | **Yes: the app didn't say the email was the problem** |
| 3 | Eventually entered a **real email address**, and then it let them continue | |
| 4 | Once signed in, the app **never asked for their interests** | **Yes, a bug** |
| 5 | The app showed **data from a previous user's account** (interests already picked) | **Yes, a serious bug: another person's data** |

**Finished?** Yes, the account was created, but only after fixing the email without the app saying why, and then they landed in someone else's data.

## Why it happened
**Password message:** the sign-up screen checks the email but never says when it's invalid; it just turns the button grey. The only visible rule was the password's "At least 8 characters", which pointed the tester the wrong way.

**Someone else's data:** the app cached its server sign-in token for up to 10 minutes without knowing which account it belonged to, and didn't clear it on sign-out. When the previous tester signed out and this tester created an account right after, the app asked the server for "my data" with the **previous tester's** token and loaded their saved interests (and other data).

## Exit interview
_(Fill in.)_

## Issues filed from this test
| Issue | Problem | Owner |
|---|---|---|
| [#107](https://github.com/CS193V-Jarvis/Jarvis/issues/107) | New account gets the previous person's data (interests already picked) | emelinafry |
| [#112](https://github.com/CS193V-Jarvis/Jarvis/issues/112) | Sign-up doesn't say what's wrong when the email is invalid (looked like a password problem) | emelinafry |

## Changes made because of this test
- **Fixed in [#108](https://github.com/CS193V-Jarvis/Jarvis/pull/108) (merged):** this tester's session exposed a serious bug. The sign-in token is now tied to the session it came from and cleared on sign-out, and the app only loads or saves account data for whoever is signed in right now, so a new account starts empty and gets the interests screen. A reinstalled app also starts signed out.
- **Clear sign-up errors, in [#115](https://github.com/CS193V-Jarvis/Jarvis/pull/115):** because this tester thought their password was the problem when it was the email, sign-up now says what's wrong under each field ("Enter an email address like name@stanford.edu", "5 of 8 characters"). The Create account button stays tappable and points to the first thing to fix (also read aloud by VoiceOver).
