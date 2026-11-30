import Foundation

// The app's side of JobPostImporter: where a tracked job's post comes from, in order.
//   1. Our jobs server, which stores each crawled role's description (server/jobs, GET /description).
//   2. The careers site's public job feed or page (JobPostImporter.fetch), for roles the server has no
//      description for (Simplify-listed roles, or Workday roles past the crawler's per-run cap).

extension JobPostImporter {
    /// Jobs already tried this launch, so a page that can't be read isn't fetched again and again.
    @MainActor private static var tried = Set<String>()

    /// Fetches and saves the post for a tracked job that has a link but no post yet. True if it saved one.
    /// Never replaces a post the student pasted.
    @MainActor
    @discardableResult
    static func importIfNeeded(_ applicationID: String, store: CareerStore) async -> Bool {
        guard let app = store.application(applicationID), (app.jobText ?? "").isEmpty,
              let url = app.postingURL, !tried.contains(applicationID) else { return false }
        tried.insert(applicationID)
        var found: String?
        if let id = app.postingID { found = try? await JobsAPI.description(postingID: id) }
        if found == nil { found = try? await fetch(postingID: app.postingID, url: url) }
        guard let text = found,
              let still = store.application(applicationID), (still.jobText ?? "").isEmpty else { return false }
        store.setJobText(applicationID, text)
        return true
    }
}
