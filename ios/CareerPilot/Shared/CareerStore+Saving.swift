import Foundation
import Observation

// Saving: the app writes all its data to one file on the phone after every change, and reads
// it back when the app opens. It also saves a copy to the account in Neon (CloudSave.swift), so the
// data follows the account to another phone. Each account gets its own file (CareerPilot-<account id>.json in
// the app's Documents folder), so people sharing a phone don't see each other's data.
//
// Every account starts empty. (The Olivia demo data in CareerStore() is for tests and previews; there's
// no demo account any more, #79.)
// Every other account starts empty (see `fresh(name:)`).
// This is the app's version of the website's save() to localStorage.
//
// Adding new data later? Add it to `Snapshot`, `snapshot()` and `apply(_:)` below.
// Every field in Snapshot is optional, so saves from older versions of the app still load:
// anything missing just keeps its demo value (like the website's migrations).

extension CareerStore {
    /// Everything the app saves, in one bundle.
    struct Snapshot: Codable {
        var name: String?
        var goalTitle: String?
        var headline: String?
        var roles: [String]?
        var industries: [String]?
        var locations: [String]?
        var startDate: String?
        /// All the start terms (#114). `startDate` still holds the first, for older app versions.
        var startTerms: [String]?
        var skills: [Skill]?
        var strengths: [String]?
        var wants: [String]?
        var stories: [Story]?
        var practice: [String: PracticeRating]?
        var applications: [JobApplication]?
        var topThree: [TopTask]?
        var blocks: [CalendarBlock]?
        var resumeVersion: Int?
        var resumeUpdated: Date?
        var bullets: [ResumeBullet]?
        var tailorID: String?
        var followUpsSent: [Date]?
        /// True once interview dates are only ones people picked. Saves without it are from before
        /// the app asked for the date, when it made one up (see apply).
        var interviewDatesArePicked: Bool?
        /// Set on accounts that started empty (see CareerStore.startedEmpty).
        var startedEmpty: Bool?
        var interests: [String]?
        var interestsStepDone: Bool?
        var jobsNear: NearPlace?
        var roleFilters: RoleFilters?
        var hiddenRoles: [String]?
        var registeredEvents: [RegisteredEvent]?
        var appearance: SavedAppearance?
        var education: Education?
        /// More schools (#265). Nil in copies saved before there could be more than one.
        var otherEducation: [Education]?
        var getStarted: GetStarted?
        var cvSummary: String?
        var memory: CareerMemory?
        var rememberActivity: Bool?
        var tailored: [String: TailoredResume]?
        var contacts: [Contact]?
        var coaching: CoachMemory?
        var checkIns: CheckInSettings?
        var askedQuestions: [AskedQuestion]?
        var prepFocusKey: String?
        var questionSets: [String: QuestionSet]?
        var jobReads: [String: JobRead]?
        var coverLetters: [String: CoverLetterDraft]?
        var resumeContact: String?
        var companyResearch: [String: CompanyResearch]?
        /// When this data was last changed.
        var savedAt: Date?
    }

    func snapshot() -> Snapshot {
        Snapshot(name: name, goalTitle: goalTitle, headline: headline, roles: roles, industries: industries,
                 locations: locations, startDate: startDate, startTerms: startTerms, skills: skills, strengths: strengths, wants: wants,
                 stories: stories, practice: practice, applications: applications, topThree: topThree,
                 blocks: blocks, resumeVersion: resumeVersion, resumeUpdated: resumeUpdated, bullets: bullets,
                 tailorID: tailorID, followUpsSent: followUpsSent, interviewDatesArePicked: true, startedEmpty: startedEmpty,
                 interests: interests, interestsStepDone: interestsStepDone, jobsNear: jobsNear,
                 roleFilters: roleFilters, hiddenRoles: hiddenRoles, registeredEvents: registeredEvents,
                 appearance: appearance, education: education, otherEducation: otherEducation, getStarted: getStarted, cvSummary: cvSummary,
                 memory: memory, rememberActivity: rememberActivity, tailored: tailored,
                 contacts: contacts, coaching: coaching, checkIns: checkIns, askedQuestions: askedQuestions, prepFocusKey: prepFocusKey, questionSets: questionSets, jobReads: jobReads, coverLetters: coverLetters,
                 resumeContact: resumeContact, companyResearch: companyResearch,
                 savedAt: savedAt == .distantPast ? nil : savedAt)
    }

    func apply(_ saved: Snapshot) {
        if let value = saved.name { name = value }
        if let value = saved.goalTitle { goalTitle = value }
        if let value = saved.headline { headline = value }
        if let value = saved.roles { roles = value }
        if let value = saved.industries { industries = value }
        if let value = saved.locations { locations = value }
        // Saves from before several start terms had just `startDate`.
        if let value = saved.startTerms { startTerms = value } else if let value = saved.startDate { startDate = value }
        if let value = saved.skills { skills = value }
        if let value = saved.strengths { strengths = value }
        if let value = saved.wants { wants = value }
        if let value = saved.stories { stories = value }
        if let value = saved.practice { practice = value }
        if let value = saved.applications { applications = value }
        if let value = saved.topThree { topThree = value }
        if let value = saved.blocks { blocks = value }
        if let value = saved.resumeVersion { resumeVersion = value }
        if let value = saved.resumeUpdated { resumeUpdated = value }
        if let value = saved.bullets { bullets = value }
        if let value = saved.tailorID { tailorID = value }
        if let value = saved.followUpsSent { followUpsSent = value }
        // Before the app asked when an interview is, it made up a date (a week after the move,
        // 10 AM). Every date on a real account from then is one of those, so clear them once and
        // they show "Date not set". The demo account's dates are real.
        if saved.interviewDatesArePicked != true && !isDemoAccount {
            for i in applications.indices { applications[i].interview = nil }
        }
        startedEmpty = saved.startedEmpty ?? false
        if let value = saved.interests { interests = value }
        // Saves from before this setting: the screen counted as done once 5 were picked.
        interestsStepDone = saved.interestsStepDone ?? ((saved.interests?.count ?? 0) >= 5)
        // Not "if let": starting over clears it.
        jobsNear = saved.jobsNear
        roleFilters = saved.roleFilters ?? RoleFilters()
        hiddenRoles = saved.hiddenRoles ?? []
        registeredEvents = saved.registeredEvents ?? []
        // Not "if let" either: starting over clears it, and setup shows it again.
        getStarted = saved.getStarted
        // A copy saved before Education existed: none was entered (the demo keeps its example).
        education = saved.education ?? (isDemoAccount ? education : Education())
        // Not "if let": starting over clears it. Copies from before #265 had only one school.
        otherEducation = saved.otherEducation ?? []
        if let value = saved.cvSummary { cvSummary = value }
        // Not "if let": starting over clears it.
        memory = saved.memory ?? CareerMemory()
        rememberActivity = saved.rememberActivity ?? true
        tailored = saved.tailored ?? [:]
        companyResearch = saved.companyResearch ?? [:]
        // A real account without one yet gets its sign-in email (loadSaved); the demo keeps its example.
        resumeContact = saved.resumeContact ?? (isDemoAccount ? resumeContact : "")
        // A copy saved before contacts existed: none were entered (the demo keeps its examples).
        contacts = saved.contacts ?? (isDemoAccount ? contacts : [])
        // Not "if let": starting over clears it.
        coaching = saved.coaching ?? CoachMemory()
        // "if let": a copy from an older version of the app (on another phone) doesn't have these, and
        // mustn't wipe them. Starting over clears them on purpose (fresh() sets them).
        if let value = saved.checkIns { checkIns = value }
        if let value = saved.askedQuestions { askedQuestions = value }
        if let value = saved.prepFocusKey { prepFocusKey = value }
        if let value = saved.questionSets { questionSets = value }
        if let value = saved.jobReads { jobReads = value }
        if let value = saved.coverLetters { coverLetters = value }
        if let value = saved.savedAt { savedAt = value }
        // Use this account's look (also when it arrives from another phone). Start over keeps it.
        if let value = saved.appearance {
            appearance = value
            value.applyToPhone()
        }
    }

    /// Everything empty, for a new account. Only the name is filled in; people add the rest.
    static func fresh(name: String) -> Snapshot {
        Snapshot(name: name, goalTitle: "", headline: "", roles: [], industries: [],
                 locations: [], startDate: "", skills: [], strengths: [], wants: [], stories: [],
                 practice: [:], applications: [], topThree: [], blocks: [], resumeVersion: 1,
                 resumeUpdated: Demo.today, bullets: [], tailorID: "", followUpsSent: [], startedEmpty: true,
                 interests: [], interestsStepDone: false, education: Education(), cvSummary: "", contacts: [],
                 checkIns: CheckInSettings(), askedQuestions: [], questionSets: [:], jobReads: [:], coverLetters: [:])
    }

    /// The file from before accounts existed (demo data). The demo account keeps it.
    private static var oldSaveFile: URL {
        URL.documentsDirectory.appending(path: "CareerPilot.json")
    }

    private var saveFile: URL {
        guard let ownerID else { return CareerStore.oldSaveFile }
        return URL.documentsDirectory.appending(path: "CareerPilot-\(ownerID).json")
    }

    /// Creates the store for this account, loads its saved file if there is one,
    /// and starts saving after every change.
    static func loadSaved(for user: AuthUser) -> CareerStore {
        let store = CareerStore()
        store.ownerID = user.id
        // No account is the demo any more (#79), so every account uses the real date and starts
        // empty. The demo data in CareerStore() stays for tests and previews.
        Demo.isOn = false
        let firstName = user.name.split(separator: " ").first.map(String.init) ?? ""
        store.ownerFirstName = firstName.isEmpty ? user.name : firstName
        let saved = (try? Data(contentsOf: store.saveFile))
            .flatMap { try? JSONDecoder().decode(Snapshot.self, from: $0) }
        if let saved, store.isDemoAccount || saved.startedEmpty == true {
            store.apply(saved)
            if saved.savedAt == nil && !store.isDemoAccount {
                // Saved before the app saved to accounts: send it up if the account has nothing yet,
                // but let any copy already saved to the account win.
                store.savedAt = Date(timeIntervalSince1970: 0)
            }
        } else if !store.isDemoAccount {
            // A new account starts empty, with just their first name. This also empties, once,
            // an account whose save is from before accounts started empty (it holds the demo data).
            store.apply(fresh(name: store.ownerFirstName))
            // Not a change the person made, so it mustn't win over data saved to the account.
            store.savedAt = .distantPast
            store.save(markChanged: false)
        }
        // The resume's contact line starts from the sign-in email (once; the student can change it).
        if !store.isDemoAccount, saved?.resumeContact == nil, store.resumeContact.isEmpty {
            store.resumeContact = user.email
        }
        CloudAI.studentNames = [store.name, store.ownerFirstName]
        store.saveOnEveryChange()
        // Then get the account's copy, if it's newer (another phone, or after reinstalling).
        Task { await store.syncWithAccount() }
        return store
    }

    /// Saves to the phone, and (for a change the person made) to the account a moment later.
    func save(markChanged: Bool = true) {
        if markChanged { savedAt = .now }
        // So the cloud AI never gets the name, even right after it's changed (#260).
        CloudAI.studentNames = [name, ownerFirstName]
        // If saving fails (it very rarely does), the app keeps working; it just won't remember this change.
        if let data = try? JSONEncoder().encode(snapshot()) {
            // iOS file protection: encrypted on the phone and unreadable until it's first unlocked.
            try? data.write(to: saveFile, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            // Left out of iCloud and computer backups (#223): those can be read by Apple or anyone with
            // the computer, and this file isn't encrypted with your key. The encrypted account copy
            // brings it back on a new phone. Set after every write, because an atomic write makes a
            // new file.
            var url = saveFile
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try? url.setResourceValues(values)
        }
        if markChanged { scheduleUpload() }
    }

    /// Starts over: the demo account gets the demo data back; any other account is emptied,
    /// keeping just the name on the account. Then saves.
    func startOver() {
        // Saved chats are kept in their own file on the phone (SavedChats.swift); start over erases them too.
        SavedChats.erase(ownerID: ownerID)
        if isDemoAccount {
            apply(CareerStore().snapshot())
        } else {
            apply(CareerStore.fresh(name: ownerFirstName.isEmpty ? name : ownerFirstName))
        }
        save()
    }

    /// Watches every saved value; when any of them changes, saves, then keeps watching.
    private func saveOnEveryChange() {
        withObservationTracking {
            _ = snapshot()
        } onChange: { [weak self] in
            // onChange runs just before the change happens, so save on the next turn.
            Task { @MainActor in
                guard let self else { return }
                if self.ignoreNextChange {
                    self.ignoreNextChange = false
                    self.save(markChanged: false)
                } else {
                    self.save()
                }
                self.saveOnEveryChange()
            }
        }
    }
}
