# Career Pilot

An all-in-one career assistant for iPhone: profile and resume, open roles that fit, applications, interview practice, coffee chats and campus career events. Its AI assistant uses **Claude** (through our server) when the student turns the cloud AI on, and **Apple Intelligence** on the phone otherwise.

| Folder | What it is |
| --- | --- |
| [`ios/`](ios/) | The iPhone app (SwiftUI, iOS 17+). More help: [`ios/README.md`](ios/README.md) |
| [`server/`](server/) | Neon Functions: `jobs` (open roles), `userdata` (encrypted account copy), `agent` (cloud AI) and `authreturn` (sign-in return page), plus `shared` (rate limits) and `tests` |
| [`evals/`](evals/) | AI evals: cases, scoring and results |
| [`user-testing/`](user-testing/) | User test notes, one file per feature |
| `jarvis-prototype.html` | The early web prototype ("Jarvis" was the codename) |

The checkpoint write-ups are [`SECRETS.md`](SECRETS.md), [`ENCRYPTION.md`](ENCRYPTION.md), [`COST-CONTROLS.md`](COST-CONTROLS.md), [`SECURITY-AUDIT.md`](SECURITY-AUDIT.md), [`AI-EVALS.md`](AI-EVALS.md), [`AI-SAFETY.md`](AI-SAFETY.md) and [`AI-CONSENT.md`](AI-CONSENT.md).

## Run the app

**Use a real iPhone.** The simulator runs the app, but the resume step in onboarding, which builds your profile from your resume, mostly doesn't work there:
- **Scan a paper resume** needs a camera, so it doesn't appear.
- The simulator's Files app starts empty, so there's no resume to choose.
- Only **Paste text** works.

Apple Intelligence also needs a supported iPhone on iOS 26.

You need a Mac with **Xcode 16 or newer**, or Xcode 26 to build the Apple Intelligence parts. A free Apple ID is enough. The app uses the team's deployed servers, so there's nothing to set up.

1. Get the code. The repo is private, so you need access on GitHub.
   ```sh
   git clone https://github.com/CS193V-Jarvis/Jarvis.git && open Jarvis/ios/CareerPilot.xcodeproj
   ```
2. **Signing (once).**
   1. Xcode → Settings → Accounts → **+** → your Apple ID.
   2. Click the blue **CareerPilot** project → **TARGETS: CareerPilot** → **Signing & Capabilities**.
   3. Set **Team** to *your name (Personal Team)*.
   4. Change **Bundle Identifier** to one only you use, for example `edu.cs193v.CareerPilot-yourinitials`.
3. **Run on your iPhone.**
   1. Plug it in, tap **Trust**, pick it at the top of Xcode and press **▶**.
   2. The first run fails, which is expected. On the phone, turn on **Settings → Privacy & Security → Developer Mode**, restart, and press **▶** again.
   3. If it says "Untrusted Developer": **Settings → General → VPN & Device Management** → your Apple ID → **Trust**.

   Free signing lasts 7 days; press **▶** again after that.
4. If a build fails after pulling, run **Product → Clean Build Folder** (⇧⌘K).

## Using it

- **Create account** with your email and a password of 8 or more characters that isn't easy to guess (common, personal or leaked passwords are turned down). There's no demo account.
- **Setup:** build your profile from your resume, then pick interests.
- **Cloud AI:** off until you turn it on in **Profile → Where your AI runs**, which shows exactly what's sent. With it off, the AI uses Apple Intelligence on the phone. On a phone without Apple Intelligence, the AI parts of the app are hidden.
- **Saving:** data is saved on the phone. It's also saved to your account, encrypted on the phone with a key from your password, so it comes back on another phone.

**What to try, tab by tab:**
- **Home:** your numbers, the Get started list, today's plan and **Ask Career Pilot**.
- **Discover:** Stanford events ranked for you, with AI briefs. **People** is for coffee chats: add a person, set a date, take notes before and after.
- **Profile:** goals, interests, start terms, skills, **Update from my resume**, and privacy settings.
- **Interview:** prep for each job: **Find prep online**, a prep brief, practice questions, **Start a mock interview** (with **Help me answer**), and **Practice with the coach**. Type your answers, or tap the microphone to speak them (on a real iPhone; the app asks for microphone and speech recognition permission the first time). Speech becomes text on the phone, and the audio is never saved. After a round, **How did it go?** takes your notes the same way (and **Recruiter call notes** on a job).
- **Jobs:** your applications, plus **open roles** from company career pages and internship lists. Tap **Save** on a role to add it to your tracker. Each application gets help for its stage: **Draft cover letter** while it's saved, **Draft follow-up** when it's time to follow up after applying, and **Prep brief** once it reaches the interview stage.

