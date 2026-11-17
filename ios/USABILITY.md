# How Career Pilot follows the 10 usability heuristics

The iPhone app is checked against Jakob Nielsen's [10 usability heuristics](https://www.nngroup.com/articles/ten-usability-heuristics/). For each one: where the app follows it, and what was changed to close gaps.

## 1. Visibility of system status
*Keep people informed about what's going on, with feedback in reasonable time.*
- Loading states everywhere data is fetched: placeholder rows on Jobs, Discover and Home's suggestions; "Getting your data…" on a new phone; a spinner on Sign in.
- Profile says whether your data is saved to your account ("Saved to your account", "Saving…", "Saved on this phone…").
- Counts: "3 of 5 picked" on the interests screen, "2 of 5 done" on Home's To do list, "Profile 60% complete", how many roles each Jobs filter has.
- **Added:** Jobs says how fresh the list is: "Updated 2 hours ago · Pull down to refresh".
- Short confirmations after actions ("Saved Stripe to your tracker").

## 2. Match between the system and the real world
*Use words and ideas people already know.*
- Everyday words: To do, Apply, Save to tracker, Applied / Interview / Offer, Internship / New grad / Co-op, "12 mi away", "Posted 3 days ago".
- Real dates on real accounts (only the shared demo account uses a fixed day).
- **Changed:** Profile's "Destination" is now **Career goal**.

## 3. User control and freedom
*Give a clear way out: undo, cancel, back.*
- Undo bar on Home after removing a task, "Can't today" and Clear completed.
- Every editor has Cancel; nothing changes until Save.
- Hidden roles on Jobs can be shown again; checked items can be unchecked.
- Start over and Sign out ask first.
- **Added:** removing an application on Jobs asks first, and suggests moving it to Closed instead.

## 4. Consistency and standards
*Same words and patterns for the same things; follow iPhone conventions.*
- iPhone patterns: tab bar, sheets with Cancel / Save or Done, swipe actions, press-and-hold menus, pull to refresh, search fields.
- One theme system: every color comes from `Theme`, so all screens match in every theme and in dark mode.
- **Changed:** screen titles now match their tabs: **Home, Discover, Profile, Interview, Jobs** (they were "Career Profile", "Interview Prep" and "Job Tracker").

## 5. Error prevention
*Stop problems before they happen.*
- Buttons stay off until a form is complete (Add a role, Plan a time block, Sign up, Continue on the interests screen until 5 are picked).
- Sign-up shows the password rule before you type.
- Picking from suggestions instead of typing avoids typos (Profile, interests, filters).
- **Added:** Plan a time block won't let you pick a time that has already passed today.

## 6. Recognition rather than recall
*Show options instead of making people remember them.*
- Tap-to-pick chips with suggestions on Profile; tiles on the interests screen; filter menus with counts on Jobs.
- Labels on every tab and most icons; hints like "Swipe right to save, left to hide".
- A tip on Home explains what + adds.
- **Added:** the tip now also mentions press and hold to remove a task.

## 7. Flexibility and efficiency of use
*Shortcuts for experienced people, without getting in the way of new ones.*
- Swipe to save or hide roles, press-and-hold menus, search on Jobs and the interests screen, Jump to on the interests screen.
- "Your start: Summer 2027" one tap in the Term filter; Best match uses your profile automatically.
- Filters, hidden roles and the look you pick are remembered.

## 8. Aesthetic and minimalist design
*Only what's needed.*
- Home is one greeting, three numbers, one Today card and one event; the Today card has a single To do list.
- Short rows instead of big cards on Jobs; tips can be dismissed with Got it.
- **Removed:** the filler "Career Pilot uses your profile…" box at the end of Profile.

## 9. Help people recognize, diagnose and recover from errors
*Plain-language errors that say what to do next.*
- "Couldn't load open roles. Check your connection and try again." with **Try again**; the same pattern on Discover.
- Sign-in errors in plain words: "That email and password don't match. Check them and try again."
- Apple Intelligence failures say why and what to try; the app falls back to "needs your attention" without it.
- Offline changes are kept on the phone and saved to your account later.

## 10. Help and documentation
*Easy-to-find, task-focused help.*
- **Added:** **Help** in Home's ⋯ menu: what each tab does and common questions (saving, Apple Intelligence, undo, appearance, the Resume tab).
- About this demo on Profile (demo account), and short footnotes where a feature needs explaining.

## Text contrast and size

**Contrast.** Every text color is checked against every background it sits on, in all 6 themes, in light and dark mode, plus white text on every interest tile color: 284 pairs, all at least **4.5:1** (WCAG 2.2 AA, 1.4.3). Run it with `npm run contrast` (or `python3 ios/scripts/check_contrast.py`); it reads the colors from the Swift files, so run it whenever you change a color. (It can also run in GitHub's checks: add `python3 ios/scripts/check_contrast.py` as a step in `.github/workflows/checks.yml`.)

Fixed in this check:
- The "done" green and "needs attention" amber were too light as text in light mode (as low as 3.6:1 and 2.8:1). Now `0x1A6B45` and `0x825600`: 5.2:1 and 5.1:1 or more on every light background.
- Interest tiles faded to 75% opacity, so the page showed through behind the white text (as low as 3.1:1). They now darken toward the corner instead, and one Business tile color was darkened: 4.95:1 or more on every tile.

**Size.**
- All text uses Apple's text styles (Body, Subheadline, Footnote, …), so it follows the iPhone's **Text Size** setting, including the larger accessibility sizes.
- No text is smaller than 12 pt; the 11 pt style is only used for small icons (chevrons, ✕). Main text is 15 to 17 pt.
- The only fixed sizes are icons: the sign-in logo, and the focus timer and chat send button, which scale with Text Size.
- At large text sizes, text wraps instead of shrinking or being cut off: interest tile names no longer shrink, job rows wrap to 2 lines (no limit at the largest sizes), and their details went from 12 pt to 13 pt. Home's rows already stack at the largest sizes.
