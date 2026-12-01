# Career Pilot iPhone app

The native iPhone version of Career Pilot, built with SwiftUI in Xcode. It has five tabs: Home, Discover, Profile, Interview and Jobs. The Resume page opens from the Profile tab. You sign in with an account, and your changes are saved on the phone and to your account, so they follow you to another phone.

You can run it on your own iPhone for free with a normal Apple ID. No paid Apple Developer account is needed.

## What you need

- A **Mac** (Xcode only runs on macOS)
- **Xcode 16 or newer**, free in the Mac App Store. It's a big download, so start it early.
- An **iPhone** and a **cable** that connects it to the Mac. Some cables only charge; you need one that carries data.

## 1. Get the code

The app is on `main`, in the `ios` folder. The repo is private, so you need access on GitHub.

```sh
git clone https://github.com/CS193V-Jarvis/Jarvis.git
```

If you already have it, switch to `main` and run `git pull`.

## 2. Sign in to Xcode (once)

1. Open Xcode.
2. Go to **Xcode → Settings → Accounts**.
3. Click **+**, choose **Apple ID**, and sign in with your normal Apple ID.

## 3. Open the project and choose your Team (once)

1. In Finder, open the `Jarvis/ios` folder and double-click **CareerPilot.xcodeproj**.
2. In Xcode's left sidebar, click the blue **CareerPilot** icon at the top. (No sidebar? Press ⌘1.)
3. Under **TARGETS**, click **CareerPilot**, then click the **Signing & Capabilities** tab.
4. Under **Team**, choose **your name (Personal Team)**.
5. Change **Bundle Identifier** to end in your initials, for example `edu.cs193v.CareerPilot-ab`. **Everyone has to do this.** The one in the project belongs to the teammate who created it, and each identifier can belong to only one Apple ID. If yours is taken, add a number (`-ab2`).

## 4. Run it on the simulator

1. At the top of the Xcode window, click the device name and choose an iPhone simulator, such as "iPhone 16".
2. Press **▶** (or **⌘R**).

A pretend iPhone opens on your screen and shows the app.

## 5. Run it on your iPhone

1. Plug the iPhone into the Mac and unlock it. If it asks **"Trust This Computer?"**, tap **Trust**.
2. In Xcode, choose **your iPhone** from the device menu and press **▶**. The first try will fail with a message about Developer Mode. That's expected.
3. On the iPhone, go to **Settings → Privacy & Security** and scroll to the very bottom. **Developer Mode** only shows up after step 2, so searching for it before then finds nothing.
4. Turn on Developer Mode and tap **Restart**. After the restart, tap **Turn On** and enter your passcode.
5. In Xcode, press **▶** again.
6. If the phone says **"Untrusted Developer"**, go to **Settings → General → VPN & Device Management**, tap your Apple ID, tap **Trust**, then open the app.

## Good to know

- **The app expires after 7 days.** That's the limit of a free Apple ID. To fix it, plug the phone in and press ▶ again.
- **At most 3 free apps per phone.** This counts apps you've installed this way, not App Store apps.
- **You need an account.** The first screen lets you sign in or tap **Create account** (your email and a password of at least 8 characters that isn't easy to guess). You stay signed in for 7 days after you last open the app. **Sign out** is at the bottom of the **Profile** tab. You need internet to sign in. After that, the app also opens offline.
- **Accounts are shared by the whole team.** They live in the team's production Neon project (`summer-lake-38311514`), so an account made on one phone works on every teammate's build. (To try changes without touching real accounts, add `-useDevelopment YES` under Product → Scheme → Edit Scheme → Run → Arguments; see `CareerPilot/Shared/AppEnvironment.swift`.) A new account starts empty, with just your name, and you add what you want: your goal, strengths and what you're looking for (Profile), today's top 3 and time blocks (Home), stories (Interview) and roles (Jobs). Press and hold a task to remove it.
- **New accounts pick their interests first.** Right after you create an account, the app asks what you're interested in: 53 areas in 8 fields (STEM, Business, Health & Medicine, Design & Arts, Media & Writing, Law, Policy & Government, Education & Research, Social Impact). Every area is on screen in a grid under its field (nothing hidden, nothing scrolls sideways), and **Jump to** at the top takes you straight to a field. Pick one and "Because you picked …" at the top suggests related areas from any field; search finds an area by topic ("design", "law", "climate"); your picks show as chips you can tap to remove. Pick at least 5. Jobs and Discover are built from your picks. Change them with **Edit interests** on Jobs or Profile. To add areas or fields, see the note at the top of `CareerPilot/Interests/InterestCatalog.swift`.
- **Real open roles on Jobs.** The Jobs tab shows real internships, new grad roles and co-ops from about 500 companies' own careers pages, many of them smaller companies, from SpaceX, Waymo and Stripe to NVIDIA, Medtronic, Pfizer, Accenture, PwC and Morgan Stanley. The team's `jobs` Neon Function collects them every 2 hours (see `server/jobs/README.md`), and the app asks it for the roles in your interest areas, newest US roles first. **Apply** opens the posting on the company's site, and **Save to tracker** adds it to your applications with the link. **See all** is built to narrow thousands of roles down fast: a filter bar pinned at the top (Type: internship, new grad or co-op; Term, like Summer 2027; Where: in the US, remote, or near a city or ZIP you type; your Degree, to hide PhD-only roles; Area; Posted; and Sort), with how many roles each choice has. Rows are short; tap one for details, Apply and Save. Swipe right to save, left to hide a role. **Companies** groups roles by company. Filters and hidden roles are saved with your account. Roles are sorted by **Best match** with your Career Profile (the roles you want, your start date, locations and skills), and each role says why it fits ("Fits: Product Manager Intern · Summer 2027"); see `CareerPilot/Jobs/ProfileMatch.swift`. For "near", your city stays on the phone: the server sends every role's map location and the phone works out the distance. Pull down on Jobs to refresh. You have to be signed in. It also reads the Simplify / Pitt CSC internship and new grad lists on GitHub, which add thousands of software, AI and data, hardware, product and quant roles from companies like Google, Apple, Microsoft, Meta and Goldman Sachs. McKinsey, Deloitte and other companies with no public listing aren't included.
- **Discover shows Stanford events for your interests.** It loads the next 3 weeks from Stanford's public events calendar (events.stanford.edu, free, no key) and keeps the ones that match your picks. A small calendar shows which days have events; tap a day to see its events, ranked for you. **Registered** and **Saved** chips narrow the list, and event type and interest are in the menu at the top right. Tap an event for its page and a link to register. Pull down to refresh. **People**, at the top of Discover, is for coffee chats.
- **Where the AI runs: Claude, with Apple Intelligence as the fallback.** The AI features below run on **Career Pilot's cloud AI**: Claude (Anthropic's API), called by the `agent` Neon Function (see `server/agent/README.md`). It's **off until you turn it on** in **Profile → Where your AI runs**, because it sends your job-search details off the phone; turning it on first shows exactly what's sent, what isn't and where it goes. With it off, or whenever it can't answer, the app uses **Apple Intelligence** on the phone instead (iPhone 15 Pro or newer with Apple Intelligence turned on, iOS 26; free, private, works offline). With neither, the AI parts don't show and everything else works the same. Building needs **Xcode 26**.
- **AI on Discover:** **Top picks for you**, 3 events with a reason each, and each event page starts with **The short version**: a summary, why it fits you, what you'd get out of it and a question to ask.
- **The AI career assistant** on Home is a chat. When a chat starts, the app gives the AI a short summary of your job search (goal, applications, interviews, follow-ups due, today's top 3, skills and stories), so it can answer questions like "Who should I follow up with?" about your real data. Your name is taken out before it leaves the phone. It can't change or send anything; it suggests the next step and which tab does it.
- **No links in AI answers.** Every AI answer goes through `AIDisplay.clean` (and the server's own filter for Claude's answers), so a link planted in a job posting or event can't reach you as something to tap. See `AI-SAFETY.md`.
- **AI on Home:**
  - **Today's focus** at the top: a short briefing and up to 3 things to do today (follow-ups due, interviews to prep, cover letters to write), each with a button that opens the right sheet. The app works out the possible actions itself and the AI picks and explains, so every button does something real. When it shows, it replaces "Needs your attention".
  - **Suggest tasks** in Today's top 3: the AI suggests 3 tasks from your data; tick the ones to add.
  - **Worth going this week**: the best Stanford event for you in the next 7 days, with why. Tap it for the event, or see all on Discover.
- **Testing the cloud AI:** sign in, turn it on in Profile, and the AI label reads "Career Pilot cloud AI". If the `agent` function isn't deployed or has no Anthropic API key, answers quietly come from Apple Intelligence instead; Xcode's console shows "cloud AI failed, using Apple Intelligence" with the reason.
- **Testing Apple Intelligence in the simulator:** the simulator borrows your Mac's Apple Intelligence, so turn it on in the Mac's System Settings and use a simulator whose iOS version is close to your Mac's macOS version (for example macOS 26.7 with an iOS 26.5 simulator, not iOS 27). A mismatch fails with "ModelManagerError 1026".
- **Career Profile is quick to fill in.** "Profile 60% complete" at the top shows the next thing to add. Each card has its own **Edit** button that opens a small editor for just that card. Roles, industries, locations, start term, strengths and what you want are chips you tap, with suggestions based on your interests (Software → "Software Engineer Intern"); you can still type your own. Skills have suggestions too, and a clear Learning / Comfortable / Strong level you change from a menu.
- **Themes.** **Appearance** (in the ⋯ menu at the top right of Home, or at the bottom of Profile) lets you pick a color theme (Classic, Ocean, Forest, Sunset, Berry, Midnight), a text style (Standard, Rounded, Serif) and Light / Dark / System. It changes right away everywhere and is saved with your account, so another phone you sign in on gets the same look. Themes are in `CareerPilot/Shared/Theme.swift`; each keeps text readable (WCAG 4.5:1) in light and dark mode.
- **Usability.** The app follows Nielsen's 10 usability heuristics; `ios/USABILITY.md` lists where. **Help** (Home → ⋯) explains each tab and answers common questions.
- **Speak or type.** In the interview coach, the mock interview and the "How did it go?" and "Recruiter call notes" sheets, you can tap the microphone and speak instead of typing. It needs a real iPhone, and the app asks for microphone and speech recognition permission the first time. Speech becomes text on the phone (`CareerPilot/Shared/LiveTranscriber.swift`), and the audio is never saved.
- **Everything is real data** (live jobs, live Stanford events, your own saved data), with two things to know:
  - **The prep brief's practice questions** come from the app's own question bank, not from the company. For company-specific prep, use **Find prep online** on the Interview tab (cloud AI).
  - **Cover letters and follow-ups** are drafted by the AI from your resume, or from a template when no AI is available, and each draft says which. The app doesn't send email; the button copies the text so you can paste it into your email.
- **There's no demo account.** Tap **Create account** with your email and a password of 8 or more characters. (A shared demo account used to be here, but anyone could take it over with the password shown on screen, #79.)
- **Your changes are saved** on the phone after every tap, and to your account a couple of seconds later (the team's `userdata` Neon Function; see `server/userdata/README.md`). Sign in on another phone, or reinstall the app, and your data comes back. Offline, it's saved on the phone and goes to your account when you're back online; when the phone's copy and the account's differ, the newer one wins. Profile shows whether it's saved to your account. One thing stays on the phone only: the city you typed for "near me" on Jobs.
- **No TestFlight.** Sending the app to people without Xcode needs the paid Apple Developer Program ($99/year).

## Working on the app together

- **Run `git pull` before you start** so you're building on everyone's latest changes.
- **Keep your signing changes out of commits.** Your Team and Bundle Identifier (step 3) are saved in `CareerPilot.xcodeproj/project.pbxproj`. If everyone commits their own, every pull ends in a merge conflict. In GitHub Desktop, uncheck that file before you click Commit. In the terminal, `git add` only the files you changed on purpose instead of `git add .`.
- **Split the work by screen.** Each tab gets its own folder in `CareerPilot/` (for example `CareerPilot/Interview/`), so two people working on different tabs rarely touch the same file.
- **New files are picked up automatically.** Add a `.swift` file anywhere inside the `CareerPilot/` folder and Xcode includes it in the app.

## Where things are

| File | What it is |
| --- | --- |
| `CareerPilot/CareerPilotApp.swift` | Where the app starts |
| `CareerPilot/ContentView.swift` | The tab bar |
| `CareerPilot/Auth/Auth.swift` | Accounts: signing up, in and out with Neon Auth, and staying signed in |
| `CareerPilot/Auth/SignInView.swift` | The sign-in and create-account screen |
| `CareerPilot/Interests/InterestCatalog.swift` | The 8 fields and 53 areas on the interests screen, and which areas are related |
| `CareerPilot/Interests/InterestsPicker.swift` | The "What are you interested in?" screen |
| `CareerPilot/Shared/CareerStore+Interests.swift` | The interest areas you picked, for finding open roles |
| `CareerPilot/Shared/AddSheets.swift` | Forms for adding a top-3 task, a time block or a resume line |
| `CareerPilot/Dashboard/` | The Home tab and its pop-up sheets |
| `CareerPilot/Profile/` | The Profile tab |
| `CareerPilot/Profile/ProfileEditors.swift` | The small per-card editors, where you mostly tap suggestions instead of typing |
| `CareerPilot/Profile/ProfileSuggestions.swift` | Suggested roles and skills for each interest area, and lists of industries, places, terms, strengths and wants |
| `CareerPilot/Profile/AppearanceCard.swift` | Appearance: color theme, text style, Light / Dark (on Profile, and in Home's ⋯ menu) |
| `CareerPilot/Profile/ProfileStrength.swift` | "Profile 60% complete" and the next thing to add |
| `CareerPilot/Profile/Resume/` | **Build your profile from your resume**: the first step after signing up, and "Update from my resume" on Profile. `ResumeFlow.swift` is the screens; `ResumeText.swift` gets the text from a PDF, photo or camera scan (on the phone); `ResumeParser.swift` reads education, skills, titles, places and interest areas without AI; `ResumeAI.swift` adds Apple Intelligence's suggestions; `ResumeFindings.swift` merges them for the review; `ResumeApply.swift` saves what you keep. Test the reader with `npm run resume:check` (sample resumes in `ios/scripts/resume_check/`) |
| `CareerPilot/Shared/Education.swift` | Education on the profile: level (including "Not in school"), school, major or program, graduation; all optional |
| `CareerPilot/Resume/` | The Resume page (opens from Profile), cover letters and tailoring |
| `CareerPilot/Interview/` | The Interview tab: practice questions, the story bank, the mock interview and the coach |
| `CareerPilot/Shared/LiveTranscriber.swift` | Speech to text on the phone, for spoken answers and notes |
| `CareerPilot/Jobs/` | The Jobs tab: stages, filters and adding roles |
| `CareerPilot/Jobs/JobPostings.swift` | Gets real open roles in your areas from the team's `jobs` Neon Function |
| `CareerPilot/Jobs/NearbyRoles.swift` | Typing a city or ZIP for "near", and distances |
| `CareerPilot/Jobs/ProfileMatch.swift` | How well a role fits your Career Profile, for Best match and "Fits:" |
| `CareerPilot/Jobs/RoleFilters.swift` | The open-role filters (type, term, where, degree, area, posted, sort) |
| `CareerPilot/Jobs/OpenRolesViews.swift` | "Open roles for you" on Jobs, and the full list with search and filters |
| `CareerPilot/Discover/` | The Discover tab: top picks, filters, event cards and each event's page |
| `CareerPilot/Events/CampusEvent.swift` | Loading Stanford events and matching them to your interests |
| `CareerPilot/Events/InterestEvents.swift` | The words and Stanford subjects each interest area looks for in events |
| `CareerPilot/AI/CloudAI.swift` | Career Pilot's cloud AI: asks the `agent` Neon Function (Claude), and whether you've turned it on |
| `CareerPilot/AI/CareerAI.swift` | Top picks and event summaries, cloud AI first with Apple Intelligence as the fallback (`withFallback`) |
| `CareerPilot/AI/CareerAssistant.swift` | The AI career assistant chat on Home, and the summary of your data it reads |
| `CareerPilot/AI/HomeAI.swift` | AI on Home: Today's focus and suggested tasks |
| `CareerPilot/AI/AIPrompts.swift` | Every Apple Intelligence prompt, in one file the eval script (`evals/`) also uses |
| `CareerPilot/AI/AIDisplay.swift` | Removes links from AI answers before they're shown |
| `CareerPilot/AI/CrisisSafety.swift` | The fixed crisis reply, checked before any message reaches an AI |
| `CareerPilot/Profile/AIPrivacyCard.swift` | Profile → Where your AI runs: turning the cloud AI on or off, and what it sends |
| `CareerPilot/Dashboard/HomeAIViews.swift` | How those look: Today's focus card, Suggest tasks sheet, Worth going this week |
| `CareerPilot/AI/AIViews.swift` | How AI results look on screen |
| `CareerPilot/Shared/Components.swift` | Pieces several pages use: chips, section titles, agent notes, draft sheets, the pop-up message |
| `CareerPilot/Shared/CareerStore.swift` | The app's data. The website's sample data is used only by the development tier's test login |
| `CareerPilot/Shared/CareerStore+Resume.swift` | Resume, tailoring and draft-writing logic |
| `CareerPilot/Shared/CareerStore+Interview.swift` | Practice questions and story logic |
| `CareerPilot/Shared/CloudSave.swift` | Saving to your account (the `userdata` Neon Function), and keeping the newer copy |
| `CareerPilot/Shared/CareerStore+Jobs.swift` | Job stages, filters and status lines |
| `CareerPilot/Shared/CareerStore+Saving.swift` | Saving to and loading from the phone (one file per account), and Start over |
| `CareerPilot/Shared/Theme.swift` | Colors from the website, in light and dark versions |

## If something goes wrong

- **Red errors in Xcode:** click the ⚠️ icon in the left sidebar to see them all, and copy the text to whoever is helping.
- **Your phone isn't in the device menu:** check **Window → Devices and Simulators**. If the phone isn't listed, try a different cable.
- **The app doesn't show the latest changes:** press **⌘B** to build, then **▶**.
