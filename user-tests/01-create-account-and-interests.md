# User test 1: Create an account and pick interests

**Feature:** sign-up and onboarding (sign-in screen → create account → "What are you interested in?")
**Tester:** _(fill in: first name or "Tester A", and how they relate to the team, e.g. "Stanford sophomore, not in CS 193V")_
**Date:** _(fill in)_ · **Device:** _(fill in: simulator or iPhone, and which build)_ · **Run by:** _(fill in)_

## Task given
> Create an account.

_(Given only the task; no explanation of the app.)_

## What happened
| Step | What the tester did | Problem? |
|---|---|---|
| 1 | Started on the sign-in screen and tried to **sign in**, then realized they didn't have an account | Yes: the sign-up path wasn't the obvious first choice for a new user |
| 2 | Found and tapped **Create account** | |
| 3 | Noticed **Try the demo** and seemed confused by it; didn't understand what it meant | Yes: the label doesn't say what the demo is |
| 4 | While creating the account, the iPhone's **Use Strong Password** appeared and filled in a strong password | Possible: unclear whether the tester knows where that password is saved or how to get it again |
| 5 | Moved on to **picking interests** | |
| 6 | Took a long time **scrolling** to find the areas they were interested in | Yes: finding areas was slow |
| 7 | Some of their interests **weren't in the list**; the areas felt too broad, not niche enough | Yes: missing and too-general areas |
| 8 | Finished picking interests and continued | |

**Finished?** Yes, the account was created and interests picked, with hesitation along the way. _(Correct this if they didn't finish.)_
**Time:** _(fill in if timed)_

## Biggest issue
**The setup was confusing overall.** The tester wasn't sure what to do first (sign in vs. create an account), what "Try the demo" meant, or how to find their interests quickly.

## Urges to explain (each one is a design problem)
- Wanted to tell them to tap **Create account** instead of Sign in.
- Wanted to explain what **Try the demo** does.
- Wanted to point them to their interest instead of letting them scroll. _(Edit to match what you actually felt.)_

## Exit interview
_(Fill in their answers, e.g.: What was easy? What was confusing? What did you expect "Try the demo" to do? Which interests were you looking for that weren't there?)_

- Interests they wanted that weren't listed: _(fill in)_

## Issues filed from this test
| Issue | Problem | Owner |
|---|---|---|
| [#93](https://github.com/CS193V-Jarvis/Jarvis/issues/93) | New users try Sign in first; Create account isn't obvious | alexb4579 |
| [#94](https://github.com/CS193V-Jarvis/Jarvis/issues/94) | "Try the demo" is confusing | alexb4579 |
| [#95](https://github.com/CS193V-Jarvis/Jarvis/issues/95) | Unclear where the suggested strong password is saved | alexb4579 |
| [#96](https://github.com/CS193V-Jarvis/Jarvis/issues/96) | Finding an interest takes too long (scrolling) | emelinafry |
| [#97](https://github.com/CS193V-Jarvis/Jarvis/issues/97) | Interests are too broad, and some are missing | emelinafry |
| [#98](https://github.com/CS193V-Jarvis/Jarvis/issues/98) | Sign-up and setup feel confusing overall | alexb4579 |

## Changes made because of this test
_(Filled in when fixes are merged.)_
