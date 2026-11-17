# User test 4: Create an account (second tester)

**Feature:** sign-up and onboarding
**Tester:** _(fill in: first name or "Tester D", not in CS 193V)_
**Date:** _(fill in)_ · **Device:** _(fill in: the same simulator as an earlier test)_ · **Run by:** Emelina

## Task given
> Sign in. _(The tester created a new account.)_

## What happened
| Step | What the tester did | Problem? |
|---|---|---|
| 1 | **Created a new account** the normal way | |
| 2 | Expected to pick interests next, but the app **skipped "What are you interested in?"** | **Yes, a bug** |
| 3 | Their **interests were already picked**, with the **previous tester's** choices | **Yes, a bug: another person's data** |

_(Add the rest of the session: where they went next, any hesitation, urges to explain.)_

## Why it happened
The app cached its server sign-in token for up to 10 minutes without knowing which account it belonged to, and didn't clear it on sign-out. When the previous tester signed out and this tester created an account right after, the app asked the server for "my data" with the **previous tester's** token and loaded their saved interests (and other data).

## Exit interview
_(Fill in.)_

## Issues filed from this test
| Issue | Problem | Owner |
|---|---|---|
| [#107](https://github.com/CS193V-Jarvis/Jarvis/issues/107) | New account gets the previous person's data (interests already picked) | emelinafry |

## Changes made because of this test
- **Fixed in [#108](https://github.com/CS193V-Jarvis/Jarvis/pull/108):** the sign-in token is now tied to the session it came from and cleared on sign-out, and the app only loads or saves account data for whoever is signed in right now. A new account starts empty and gets the interests screen.
