# Career Pilot iPhone app

The native iPhone version of Career Pilot, built with SwiftUI in Xcode. It's being rebuilt from the web prototype one screen at a time. All five tabs are built: Dashboard, Career Profile, Resume & Cover Letters, Interview Prep and Job Tracker. Changes are saved on the phone. Still to come: the AI chat.

You can run it on your own iPhone for free with a normal Apple ID. No paid Apple Developer account is needed.

## What you need

- A **Mac** (Xcode only runs on macOS)
- **Xcode 16 or newer**, free in the Mac App Store. It's a big download, so start it early.
- An **iPhone** and a **cable** that connects it to the Mac. Some cables only charge; you need one that carries data.

## 1. Get the code

The app is on the **`ios-app` branch**, not `main`. If you don't see an `ios` folder, you're on the wrong branch. In GitHub Desktop, use **Current Branch → ios-app**.

If you don't have the repo yet:

```sh
git clone https://github.com/CS193V-Jarvis/Jarvis.git
cd Jarvis
git checkout ios-app
```

If you already have it:

```sh
git fetch
git checkout ios-app
git pull
```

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
- **Your changes are saved** on the phone after every tap, so they're still there after you close the app. **Reset the demo**, at the bottom of the Dashboard, starts over. Deleting the app also erases its data.
- **No TestFlight.** Sending the app to people without Xcode needs the paid Apple Developer Program ($99/year).

## Working on the app together

- **Run `git pull` before you start** so you're building on everyone's latest changes.
- **Keep your signing changes out of commits.** Your Team and Bundle Identifier (step 3) are saved in `CareerPilot.xcodeproj/project.pbxproj`. If everyone commits their own, every pull ends in a merge conflict. In GitHub Desktop, uncheck that file before you click Commit. In the terminal, `git add` only the files you changed on purpose instead of `git add .`.
- **Split the work by screen.** Each tab gets its own folder in `CareerPilot/` (for example `CareerPilot/Dashboard/`), so two people working on different tabs rarely touch the same file.
- **New files are picked up automatically.** Add a `.swift` file anywhere inside the `CareerPilot/` folder and Xcode includes it in the app.

## Where things are

| File | What it is |
| --- | --- |
| `CareerPilot/CareerPilotApp.swift` | Where the app starts |
| `CareerPilot/ContentView.swift` | The tab bar |
| `CareerPilot/Dashboard/` | The Dashboard and its pop-up sheets |
| `CareerPilot/Profile/` | The Career Profile page and its edit sheets |
| `CareerPilot/Resume/` | The Resume & Cover Letters page |
| `CareerPilot/Interview/` | The Interview Prep page: practice questions and the story bank |
| `CareerPilot/Jobs/` | The Job Tracker page: stages, filters and adding roles |
| `CareerPilot/Shared/Components.swift` | Pieces several pages use: chips, section titles, agent notes, draft sheets, the pop-up message |
| `CareerPilot/Shared/CareerStore.swift` | The app's data, starting with the same demo data as the website |
| `CareerPilot/Shared/CareerStore+Resume.swift` | Resume, tailoring and draft-writing logic |
| `CareerPilot/Shared/CareerStore+Interview.swift` | Practice questions and story logic |
| `CareerPilot/Shared/CareerStore+Jobs.swift` | Job stages, filters and status lines |
| `CareerPilot/Shared/CareerStore+Saving.swift` | Saving to and loading from the phone, and Reset the demo |
| `CareerPilot/Shared/Theme.swift` | Colors from the website, in light and dark versions |

## If something goes wrong

- **Red errors in Xcode:** click the ⚠️ icon in the left sidebar to see them all, and copy the text to whoever is helping.
- **Your phone isn't in the device menu:** check **Window → Devices and Simulators**. If the phone isn't listed, try a different cable.
- **The app doesn't show the latest changes:** press **⌘B** to build, then **▶**.
