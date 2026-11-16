import Foundation
import Observation

// Saving: the app writes all its data to one file on the phone after every change, and reads
// it back when the app opens. Each account gets its own file (CareerPilot-<account id>.json in
// the app's Documents folder), so people sharing a phone don't see each other's data.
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
    }

    func snapshot() -> Snapshot {
        Snapshot(name: name, goalTitle: goalTitle, headline: headline, roles: roles, industries: industries,
                 locations: locations, startDate: startDate, skills: skills, strengths: strengths, wants: wants,
                 stories: stories, practice: practice, applications: applications, topThree: topThree,
                 blocks: blocks, resumeVersion: resumeVersion, resumeUpdated: resumeUpdated, bullets: bullets,
                 tailorID: tailorID, followUpsSent: followUpsSent)
    }

    func apply(_ saved: Snapshot) {
        if let value = saved.name { name = value }
        if let value = saved.goalTitle { goalTitle = value }
        if let value = saved.headline { headline = value }
        if let value = saved.roles { roles = value }
        if let value = saved.industries { industries = value }
        if let value = saved.locations { locations = value }
        if let value = saved.startDate { startDate = value }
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
    }

    /// The file from before accounts existed. The first account to sign in on the phone keeps it.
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
        let fileManager = FileManager.default
        if !fileManager.fileExists(atPath: store.saveFile.path()),
           fileManager.fileExists(atPath: oldSaveFile.path()) {
            try? fileManager.moveItem(at: oldSaveFile, to: store.saveFile)
        }
        if let data = try? Data(contentsOf: store.saveFile),
           let saved = try? JSONDecoder().decode(Snapshot.self, from: data) {
            store.apply(saved)
        } else {
            // A new account starts with the demo data, but with their own name on it.
            let firstName = user.name.split(separator: " ").first.map(String.init) ?? ""
            if !firstName.isEmpty { store.name = firstName }
        }
        store.saveOnEveryChange()
        return store
    }

    func save() {
        // If saving fails (it very rarely does), the app keeps working; it just won't remember this change.
        guard let data = try? JSONEncoder().encode(snapshot()) else { return }
        try? data.write(to: saveFile, options: .atomic)
    }

    /// Starts the demo over: puts back all the demo data (keeping your name) and saves it.
    func resetDemo() {
        let keptName = name
        apply(CareerStore().snapshot())
        name = keptName
        save()
    }

    /// Watches every saved value; when any of them changes, saves, then keeps watching.
    private func saveOnEveryChange() {
        withObservationTracking {
            _ = snapshot()
        } onChange: { [weak self] in
            // onChange runs just before the change happens, so save on the next turn.
            DispatchQueue.main.async {
                self?.save()
                self?.saveOnEveryChange()
            }
        }
    }
}
