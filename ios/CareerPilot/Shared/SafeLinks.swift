import Foundation

// Links that come from outside data (job boards, the Simplify lists, Stanford Events, web search)
// are only opened when they're ordinary secure web pages (#81). Anything else, like tel:, sms:,
// another app's link, a plain http page or an address with a password in it, isn't shown, so
// tapping Apply can never call, text or open another app.
// The jobs function checks the same thing when it collects roles (server/jobs/src/clean.ts).

extension URL {
    /// This link if it's a normal https web page; otherwise nil.
    var safeWebLink: URL? {
        guard scheme?.lowercased() == "https", let host = host(), !host.isEmpty, host.contains("."),
              user() == nil, password() == nil else { return nil }
        return self
    }
}
