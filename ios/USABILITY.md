# How Career Pilot follows the 10 usability heuristics

The iPhone app is checked against Jakob Nielsen's [10 usability heuristics](https://www.nngroup.com/articles/ten-usability-heuristics/). For each one: where the app follows it, and what was changed to close gaps.

## 1. Visibility of system status
*Keep people informed about what's going on, with feedback in reasonable time.*
- Loading states everywhere data is fetched: placeholder rows on Jobs, Discover and Home's suggestions; "Getting your data…" on a new phone; a spinner on Sign in.
- Profile says whether your data is saved to your account ("Saved to your account", "Saving…", "Saved on this phone…").
- **Changed:** Home's Applications, Interviews and Goals row shows from the start, with Get started under it on a new account, instead of Get started taking its place (#213).
- Counts: "3 of 5 picked" on the interests screen, "2 of 5 done" on Home's To do list, "Profile 60% complete", how many roles each Jobs filter has.
- **Added:** Jobs says how fresh the list is: "Updated 2 hours ago · Pull down to refresh".
- **Added:** setup ends on **You're all set**, which says what your picks found ("14 open roles", "6 upcoming events") before the app opens, instead of dropping you on Home.
- Short confirmations after actions ("Saved Stripe to your tracker").

## 2. Match between the system and the real world
*Use words and ideas people already know.*
- Everyday words: To do, Apply, Save to tracker, Applied / Interview / Offer, Internship / New grad / Co-op, "12 mi away", "Posted 3 days ago".
- Real dates on real accounts (only the shared demo account uses a fixed day).
- **Changed:** Profile's "Destination" is now **Career goal**.

## 3. User control and freedom
*Give a clear way out: undo, cancel, back.*
- Undo bar on Home after removing a task, "Can't today" and Clear completed.
- **Changed:** a time block marked Done stays on Today, crossed out like a finished task, until Clear completed (with Undo). Tap its circle to uncheck it (#198).
- Every editor has Cancel; nothing changes until Save.
- Hidden roles on Jobs can be shown again; checked items can be unchecked.
- **Changed:** on the resume review, tapping a chip (roles, skills, interests…) turns it off instead of deleting it, so a second tap puts it back. Only chips with a ✓ are added (#191).
- Start over and Sign out ask first.
- **Removed:** the "Connect Google" button at the bottom of Profile (#196). Ways to sign in still lists how you sign in, with Disconnect; signing in with Google is on the sign-in screen.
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
- **Fixed:** importing a resume no longer reads a job's header as one of its bullets, including two-line headers (organization and place, then role and dates). Bullets a PDF wrapped onto the next line are joined back, and long lines are kept whole. Each experience gets its own section, even two jobs with the same title, on the import review and the Resume page, where its heading (Edit) and each line (tap it) are edited separately (#194).
- **Fixed:** moving an application to Interview used to make up a date (a week later, 10 AM), so a real interview could show as "Sunday". Now it asks when the interview is (or **Not scheduled yet**), the date can be changed from the job card, the Interview tab and the prep brief, and an interview with no date says **Date not set** instead of counting down to a guess. Dates the app made up before were cleared once.

## 6. Recognition rather than recall
*Show options instead of making people remember them.*
- **Changed:** Profile's **Where your AI runs** lists what each AI feature sends, feature by feature, and **What's sent** shows it again any time. **What Career Pilot remembers** has two parts, Discover and Interview practice, each saying what's kept and where (#195).
- Tap-to-pick chips with suggestions on Profile; tiles on the interests screen; filter menus with counts on Jobs.
- Labels on every tab and most icons; hints like "Swipe right to save, left to hide".
- A tip on Home explains what + adds.
- **Added:** the tip now also mentions press and hold to remove a task.

## 7. Flexibility and efficiency of use
*Shortcuts for experienced people, without getting in the way of new ones.*
- Swipe to save or hide roles, press-and-hold menus, search on Jobs and the interests screen, Jump to on the interests screen.
- "Yours: Spring 2027" and "Yours: Summer 2027", one tap each in the Term filter (you can pick several start terms, #114); Best match uses your profile automatically.
- Filters, hidden roles and the look you pick are remembered.

## 8. Aesthetic and minimalist design
*Only what's needed.*
- **Removed:** about 45 lines of small grey text that only explained what a section or button does (#215). Kept: AI and sample-data labels, what's sent to the AI, warnings, empty-state directions and gesture hints.
- Home is one greeting, three numbers, one Today card and one event; the Today card has a single To do list.
- **Changed:** coffee chats moved from Jobs to Discover, which now has Events and People (a switch under the title). A person's page no longer has "About this role", "Record a chat and make notes" or "We had a chat today"; **Set up a coffee chat** picks the chat's date and time, like an interview's date on Jobs, and **We had the chat** marks it done (with Undo). Notes are split into **Before the chat** (questions, what you know about them) and **After the chat** (what you learned).
- Short rows instead of big cards on Jobs; tips can be dismissed with Got it.
- **Removed:** the Timeline screen on Jobs (every date, week by week). The dates still drive check-in reminders and the "Next:" line on Profile.
- **Changed:** a new account's Home shows **Get started** (four first steps, "1 of 4 done") in place of the numbers row, and the + tip waits until it's done or hidden.
- **Removed:** the filler "Career Pilot uses your profile…" box at the end of Profile.
- **Removed:** the All, Free and Online chips on Discover (#201, #202). Their numbers counted 3 weeks of events while the page shows one day, which confused testers. Registered and Saved stay; event cards and pages still say when an event is free or online.

## 9. Help people recognize, diagnose and recover from errors
*Plain-language errors that say what to do next.*
- "Couldn't load open roles. Check your connection and try again." with **Try again**; the same pattern on Discover.
- Sign-in errors in plain words: "That email and password don't match. Check them and try again."
- Apple Intelligence failures say why and what to try; the app falls back to "needs your attention" without it.
- Offline changes are kept on the phone and saved to your account later.

## 10. Help and documentation
*Easy-to-find, task-focused help.*
- **Added:** an app tour. **You're all set** offers it at the end of setup, and **Take the tour** in Home's ⋯ menu starts it again. It walks through the real tabs one at a time, with a short card above the tab bar (Back, Next, Skip tour).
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

## WCAG 2.2 Level AA

How the iPhone app stands against [WCAG 2.2](https://www.w3.org/TR/WCAG22/) Level A and AA. "Checked" means verified in the code or with `npm run contrast`; "test" means it needs a person with VoiceOver (script below). The website prototype is a separate product and isn't covered here.

| Criterion | Status | How |
| --- | --- | --- |
| 1.1.1 Non-text content (A) | Checked | Icon-only buttons have spoken labels (Refresh, Send, Dismiss, Edit…); decorative icons are hidden from VoiceOver |
| 1.3.1 Info and relationships (A) | Checked, test | Section titles are headings; checkboxes say Done / Not done; verify reading order with VoiceOver |
| 1.3.4 Orientation (AA) | Checked | Portrait and landscape |
| 1.3.5 Identify input purpose (AA) | Checked | Sign-in fields set name, email and password content types, so AutoFill works |
| 1.4.1 Use of color (A) | Checked | Done items are also crossed out with a check; selected chips also change shape and fill; stages have text labels |
| 1.4.3 Contrast, text (AA) | Checked | 4.5:1 or more for every text color on every background, all 6 themes, light and dark (`npm run contrast`) |
| 1.4.4 Resize text (AA) | Checked | All text uses Apple text styles and follows Text Size, up to the accessibility sizes |
| 1.4.10 Reflow (AA) | Checked | One column; text wraps instead of being cut off at large sizes |
| 1.4.11 Non-text contrast (AA) | **Fixed** | Edges of text boxes, outlined chips, filter pills, the Ask bar and the chat box were 1.2 to 1.4:1; now `Theme.border`, 3.2:1 or more (checked by `npm run contrast`). Checkboxes and icons are 6:1 or more |
| 2.1.1 Keyboard (A) | Test | Standard SwiftUI controls; verify with Switch Control or a keyboard on iPad |
| 2.2.1 Timing adjustable (A) | Checked | Home's Undo bar has no time limit; confirmation messages are also announced and stay 6 seconds with VoiceOver on |
| 2.4.3 Focus order (A) | Test | Verify with VoiceOver |
| 2.4.6 Headings and labels (AA) | Checked | Every screen and section has a title; buttons say what they do |
| 2.4.11 Focus not obscured (AA, new) | Test | The Undo bar sits in its own space above the tab bar; verify nothing focused is hidden behind it or sheets |
| 2.5.3 Label in name (A) | Checked | Spoken labels start with the visible words ("Draft follow-up to Stripe") |
| 2.5.7 Dragging movements (AA, new) | Checked | Swipe to save or hide a role has buttons in the role's details; no other gestures are required |
| 2.5.8 Target size (AA, new) | Checked | Buttons are 44 pt; chips and pills 36 pt (24 pt is the minimum) |
| 3.2.3 Consistent navigation (AA) | Checked | The same tab bar everywhere |
| 3.2.6 Consistent help (A, new) | Checked | Help is in the same place (Home → ⋯) |
| 3.3.1 Error identification (A), 3.3.3 Error suggestion (AA) | Checked | Plain errors that say what to do; form problems shown by the field |
| 3.3.7 Redundant entry (A, new) | Checked | Nothing asks for the same information twice; the profile pre-fills suggestions |
| 3.3.8 Accessible authentication (AA, new) | Checked | No puzzles or memory tests; paste and password managers work |
| 4.1.2 Name, role, value (A) | Checked, test | Labels, toggle traits and values on custom controls; verify with VoiceOver |
| 4.1.3 Status messages (AA) | **Fixed** | Confirmation messages ("Saved Stripe to your tracker") disappeared without being read; now announced to VoiceOver |

### VoiceOver test script (about 15 minutes)
Turn on VoiceOver (Settings → Accessibility → VoiceOver, or triple-click the side button if set up). Swipe right to move, double-tap to activate.

1. **Sign in:** each field says its name; a wrong password reads the error.
2. **Home:** headings read in order (Today, To do); a task's checkbox says the task, then Done / Not done; checking one says the new state; "Clear completed" offers Undo and VoiceOver announces it.
3. **Jobs:** filter pills say their name and value; a role reads title, company, place; the role's details have Save and Hide buttons (no swiping needed); saving announces "Saved … to your tracker".
4. **Profile:** each card's Edit button says which card; in an editor, suggestion chips say "Add …" and picked chips "Remove …".
5. **Interests:** tiles say the area and Selected; the counter above Continue reads how many are picked.
6. **Large text:** Settings → Accessibility → Display & Text Size → Larger Text at the biggest size: nothing is cut off and nothing overlaps.

Write down anything that's silent, read twice, out of order or unreachable, and file it as an issue with the `accessibility` label.
