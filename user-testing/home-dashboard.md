# Home screen: user testing notes

**Feature:** The Home tab, including the AI chat opened from "Ask Career Pilot anything".
**Source:** P1: external user interview notes ("Untitled document-139.pdf") and the interviewer's session details (date, device and tasks), organized by feature. P2: interviewer's notes (Emelina), told to Claude Code and written up on 2026-11-17.

## Testers

| Tester | Date and time | Device |
| --- | --- | --- |
| P1 | Monday, November 16, 2026, 9:00 PM | iPhone 18 simulator |
| P2 | *Not recorded* (2026-11-17) | *Not recorded* |

Testers' names aren't included, for privacy.

## P1

### Task given to the tester

Ask the AI for help with something career-related, and add a time block or a task to the Home page.

### Completed?

**Yes.**

- **Ask the AI:** P1 typed "i need resume help". "Ai Responded shortly with an accurate response."
- **Add a time block or task:** P1 chose a task: "clicked add task, typed in task".

### Navigation path

1. Home: "Immediately drawn to the ai chat", typed "i need resume help".
2. Scrolled down, clicked add task, typed in a task.

### Mistakes, hesitation and backtracking

- **Time block:** "Confusion Unclear what a time block is."

No mistakes or backtracking are recorded for Home.

### Exit interview feedback

- On the AI chat: "Wishes there was a way to save previous chats like the style of chatgpt where conversations are held." (paraphrased in the notes)
- On time blocks: "i am not sure what time block is so maybe a description of what it does would be nice, like but not overwhelming, only if you click on it or something"

### What worked

- P1 was "immediately drawn to the ai chat" and got a quick, accurate answer.

### Usability problems identified

| # | Problem | Evidence from the notes | Severity (0–4) |
| --- | --- | --- | --- |
| 1 | "Time block" isn't understood | "Confusion Unclear what a time block is"; "i am not sure what time block is" | *Not rated* |
| 2 | P1 wanted to save previous AI chats and come back to them | "Wishes there was a way to save previous chats like the style of chatgpt" | *Not rated* |

### Recommended changes

| # | Change | Suggested by | Status |
| --- | --- | --- | --- |
| 1 | A short description of what a time block is, shown only when tapped, so it isn't overwhelming | Tester (P1) | Not started |
| 2 | Save previous AI chats in a list to go back to, like ChatGPT | Tester (P1) | Not started |

### Related GitHub issues

- **None found for either problem** (searched open and closed issues on 2026-11-17).
- Possibly related: **#99 (open)** "Home doesn't make the first step clear", found in a different user test. A time-block explanation could fit the same first-use help.
- Context: **#37 (closed)** "Connect the AI career assistant on Home to Apple Intelligence". The chat keeps the conversation for follow-up questions, but doesn't save past chats.

## P2

### Task given to the tester

Once on the home page, use the app the way you would if you'd just downloaded it from the App Store. (Open-ended on purpose.)

### Completed?

**Open-ended task.** P2 explored Profile, Jobs and Discover on their own, but stalled on Home and never used the AI chat.

### Navigation path

1. Home: **hesitated**, not sure what to do next.
2. Looked at the **Applications, Interviews and Goals** numbers.
3. Went to **Profile** and **edited their interests**.
4. Went to **Jobs** and tapped through several positions.
5. Went to **Discover**, looked through events and tapped into some.

### Mistakes, hesitation and backtracking

- **Hesitated on Home**, not sure what to do next.
- **Never touched "Ask Career Pilot"** (the AI chat), which surprised the interviewer.
- The **Applications, Interviews and Goals** headings confused them: they didn't know where to go to add applications, interviews or goals.

### Exit interview feedback

- Would use the app themselves and thought it was **very cool**.
- Wished it were **more intuitive** about what to click.
- It would **take them a while to process** the features.

### What worked

- Found **Edit interests** on Profile, and browsed Jobs and Discover without help.

### Usability problems identified

| # | Problem | Evidence from the notes | Severity (0–4) |
| --- | --- | --- | --- |
| 1 | Home doesn't make the first step clear | "They hesitated at the home screen not sure what to do next" | *Not rated* |
| 2 | The Applications, Interviews and Goals numbers are confusing | "did not know where to go to add applications, interviews, or goals" | *Not rated* |
| 3 | The AI chat isn't noticed | "They did not even touch the Career Pilot chat" | *Not rated* |
| 4 | Not intuitive enough about what to tap | "wished the app were more intuitive in terms of what they should click" | *Not rated* |

Note: Talia's P1 went straight to the AI chat, so problem 3 didn't happen for everyone.

### Recommended changes

| # | Change | Suggested by | Status |
| --- | --- | --- | --- |
| 1 | A Get started card on Home for new accounts (steps that open the right place) | Team | Not started (#99) |
| 2 | Make the numbers clear shortcuts, with how to add to each | Team | Not started (#100) |
| 3 | Make Ask Career Pilot inviting, with example questions | Team | Not started (#101) |
| 4 | A short first-run tour and one clear main action per screen | Tester / team | Not started (#102) |

### Related GitHub issues

- **#99** Home doesn't make the first step clear
- **#100** Applications, Interviews and Goals numbers are confusing
- **#101** Nobody notices Ask Career Pilot
- **#102** The app isn't intuitive enough about what to tap

## Original notes

**P1:**

> Home screen:
>
> Feature : home screen:
> Confusion Unclear what a time block is
> Immediately drawn to the ai chat, started typing in "i need resume help"
> - Ai Responded shortly with an accurate response.
> - Wishes there was a way to save previous chats like the style of chatgpt where conversations are held.
>
> Scrolled down, clicked add task, typed in task
> " i am not sure what time block is so maybe a description of what it does would be nice, like but not overwhelming, only if you click on it or something"

**P2** (Emelina):

> My  test was quite broad. Once the user got to the main home page I asked the user to simply use the app as they would if they had just downloaded it on their phone from the apple store. They hesitated at the home screen not sure what to do next. They did not even touch the Career Pilot chat anything which was surprising. The Applications, Interviews, and Goals heading seemed to confuse them since they did not know where to go to add applications, interviews, or goals. The user then explored the profile page and edited their interests. The user then explored the Jobs section clicking on various positions before heading to the discover page where they looked for different events and clicked on them. In the exit interview the user said they would use the app in their personal app and thought it was very cool. They also implied they wished the app were more intuitive in terms of what they should click and that it would take them a while to process the features.
