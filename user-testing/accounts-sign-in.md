# Accounts and sign-in: user testing notes

**Feature:** Creating an account and signing in (the sign-in screen), then picking interests ("What are you interested in?") on first sign-up.
**Source:** Interviewers' notes, told to Claude Code and written up on 2026-11-17. P1 was run by Alex, P2 by Emelina.

Write only what the notes record. If something wasn't recorded, write *Not recorded*.

## Testers

| Tester | Date | Device / build |
| --- | --- | --- |
| P1 | *Not recorded* | *Not recorded* |
| P2 | *Not recorded* (2026-11-17) | Simulator, a build from before #108; the same simulator as an earlier tester |

Testers' names aren't included, for privacy.

## P1

### Task given to the tester

Create an account.

### Completed?

**Yes, with hesitation.** P1 created an account and picked interests.

### Navigation path

1. Sign-in screen: tried to **sign in** first.
2. Realized they didn't have an account and tapped **Create account**.
3. Filled in the form; the iPhone's **Use Strong Password** filled in a password.
4. **What are you interested in?**: scrolled for a long time to find their areas, then picked them.

### Mistakes, hesitation and backtracking

- Tried **Sign in** before realizing they needed to **Create account**.
- **Try the demo** seemed to confuse them; they didn't understand what it meant.
- Took a long time **scrolling** to find their interests.

### Exit interview feedback

- *Not recorded.* The interviewer noted: some of their interests weren't in the list, and the areas weren't niche enough; the biggest issue was that **the setup was confusing**.

### Usability problems identified

| # | Problem | Evidence from the notes | Severity (0–4) |
| --- | --- | --- | --- |
| 1 | New users try Sign in first; Create account isn't obvious | "At first they tried to sign in but then realized they do not have an account" | *Not rated* |
| 2 | "Try the demo" isn't understood | "did not understand what it meant" | *Not rated* |
| 3 | Unclear whether the tester can find the suggested strong password again | "I am not sure if the use has a way to remember that strong password" | *Not rated* |
| 4 | Finding an interest takes too long | "it took them forever to scroll down to what they were interested in" | *Not rated* |
| 5 | Interests too broad, some missing | "not niche enough. The user had interests not included" | *Not rated* |
| 6 | The setup is confusing overall | "The biggest issue was that the set up was confusing" | *Not rated* |

### Recommended changes

| # | Change | Suggested by | Status |
| --- | --- | --- | --- |
| 1 | Make "Create account" the obvious path for new users | Team | Not started (#93) |
| 2 | Say what the demo is ("Look around with sample data") | Team | Not started (#94) |
| 3 | Tell people the suggested password is saved in the Passwords app | Team | Not started (#95) |
| 4 | Make search impossible to miss on the interests screen; keep Jump to under it | Team | Not started (#96) |
| 5 | Let people add their own interest; add more specific areas | Tester / team | Not started (#97) |
| 6 | Show the steps ("Step 1 of 2") and why interests matter | Team | Not started (#98) |

### Related GitHub issues

- **#93** New users try Sign in first; Create account isn't obvious
- **#94** "Try the demo" is confusing
- **#95** Tell people where the suggested strong password is saved
- **#96** Finding an interest takes too long
- **#97** Interests are too broad, and some are missing
- **#98** Sign-up and setup feel confusing overall

## P2

### Task given to the tester

Make an account.

### Completed?

**Yes, but with problems.** The account was created only after the tester fixed the email without the app saying why, and then they landed in another person's data.

### Navigation path

1. Create account: typed **gibberish for the email**.
2. Couldn't continue; thought the **password was too short**.
3. Entered a **real email address**, then the account was created.
4. Signed in: the app **skipped the interests screen** and showed **a previous user's data** (interests already picked).

### Mistakes, hesitation and backtracking

- The **Create account** button stayed grey and the only hint was "At least 8 characters" under the password, so the tester thought the password was the problem. The real problem was the email.
- After signing in, they never got the interests step, because the app had loaded the previous tester's saved interests.

### Exit interview feedback

- *Not recorded.*

### Usability problems identified

| # | Problem | Evidence from the notes | Severity (0–4) |
| --- | --- | --- | --- |
| 1 | A new account showed the previous tester's data (and skipped the interests step) | "the app included data from a previous users login" | 4 (fix before release) |
| 2 | Sign-up doesn't say when the email is invalid; it looked like a password problem | "it said their password did not have at least 8 characters. However the actual issue was that the user had put in gibberish for the email" | *Not rated* |

**Why problem 1 happened:** the app cached its server sign-in token for up to 10 minutes without knowing which account it belonged to, and didn't clear it on sign-out, so a new account loaded the previous person's saved data.

### Recommended changes

| # | Change | Suggested by | Status |
| --- | --- | --- | --- |
| 1 | Tie the sign-in token to the session it came from, clear it on sign-out, and only load or save data for the account signed in; start signed out after reinstalling | Team | **Done (#108)** |
| 2 | Say what's wrong under each field ("Enter an email address like name@stanford.edu", "5 of 8 characters"); keep the button tappable and point to the first problem | Team | **Done (#115)** |

### Related GitHub issues

- **#107 (closed)** New account gets the previous person's data. Fixed by **#108**.
- **#112 (closed)** Sign-up doesn't say what's wrong when the email is invalid. Fixed by **#115**.

## Original notes

**P1** (Alex):
> Ok so my first task was for the user to create an account. At first they tried to sign in but then realized they do not have an account so they clicked create an account. The try the demo button looked like it confused them because they did not understand what it meant. When creating account, use strong password came up and autofilled a strong password for them. However I am not sure if the use has a way to remember that strong password. Ok then the user picked what they were interested in. However it took them forever to scroll down to what they were interested in. Also I think the sections of professional interests were not niche enough. The user had interests not included. The biggest issue was that the set up was confusing.

**P2** (Emelina):
> I did another user test and told them to sign in. hwoeevr this time it did not tell them to pick their interests.
>
> tthey creted an account just normally. the interests were already picked based on what a previous user had done.
>
> Basically I asked the user to make an account. At first the app did not let them login because it said their password did not have at least 8 characters. However the actual issue was that the user had put in gibberish for the email and the app did not let the user login until they had entered a legitiate email. Once the user logged in there was no part where the app asked for their interests and the app included data from a previous users login. I realized that was a serious bug and fortunately fixed it due to this users input.
