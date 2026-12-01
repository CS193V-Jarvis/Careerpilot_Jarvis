import Foundation

// Which servers the app talks to: production (the default) or development.
//
// Each tier is its own Neon project with its own sign-in (Neon Auth), database and functions, so
// accounts and data in one never show up in the other (see neon.ts).
//   production   the real app. Every normal build uses it. Neon project summer-lake-38311514
//                (the team's shared project from December 2026), branch "production".
//   development  for trying changes without touching real accounts. Only when you ask for it:
//                in Xcode, Product > Scheme > Edit Scheme > Run > Arguments, add
//                "-useDevelopment YES" under "Arguments Passed On Launch". Untick it to go back.
//                The demo login (test@example.com / test1234) works there too.
//
// The addresses below aren't secrets: an app has to know where its servers are. The secrets
// (database passwords) never leave the server; each tier's are in its own gitignored env file.

/// A "Continue with …" sign-in. The raw value is Neon Auth's provider id.
enum SignInProvider: String, CaseIterable, Identifiable {
    case google, apple, github, microsoft
    var id: String { rawValue }
    var name: String {
        switch self {
        case .google: "Google"
        case .apple: "Apple"
        case .github: "GitHub"
        case .microsoft: "Microsoft"
        }
    }
    var symbol: String {
        switch self {
        case .google: "g.circle.fill"
        case .apple: "apple.logo"
        case .github: "chevron.left.forwardslash.chevron.right"
        case .microsoft: "square.grid.2x2.fill"
        }
    }
    /// The provider's own logo in Assets, where its brand rules ask for it (Google's "G", #141).
    /// nil uses `symbol`.
    var logo: String? { self == .google ? "GoogleG" : nil }
}

enum AppEnvironment: String {
    case production
    case development

    /// Set by the "-useDevelopment YES" launch argument; production otherwise.
    static let current: AppEnvironment =
        UserDefaults.standard.bool(forKey: "useDevelopment") ? .development : .production

    /// Neon Auth: production's is public (it's here); development's is NEON_AUTH_BASE_URL in .env.development.
    var authBaseURL: URL {
        switch self {
        case .production: URL(string: "https://ep-delicate-grass-be52zucw.neonauth.c-9.us-east-2.aws.neon.tech/neondb/auth")!
        case .development: URL(string: "https://ep-gentle-queen-be2l2tra.neonauth.c-9.us-east-2.aws.neon.tech/neondb/auth")!
        }
    }

    /// The jobs function (server/jobs). `neon functions get jobs` prints it for a tier.
    var jobsBaseURL: URL {
        switch self {
        case .production: URL(string: "https://br-red-recipe-beau1w1u-jobs.compute.c-9.us-east-2.aws.neon.tech")!
        case .development: URL(string: "https://br-gentle-cloud-bemj5ec0-jobs.compute.c-9.us-east-2.aws.neon.tech")!
        }
    }

    /// The userdata function's /data (server/userdata).
    var userDataURL: URL {
        switch self {
        case .production: URL(string: "https://br-red-recipe-beau1w1u-userdata.compute.c-9.us-east-2.aws.neon.tech/data")!
        case .development: URL(string: "https://br-gentle-cloud-bemj5ec0-userdata.compute.c-9.us-east-2.aws.neon.tech/data")!
        }
    }

    /// The agent function (server/agent): the cloud AI, when the student turns it on.
    var agentBaseURL: URL {
        switch self {
        case .production: URL(string: "https://br-red-recipe-beau1w1u-agent.compute.c-9.us-east-2.aws.neon.tech")!
        case .development: URL(string: "https://br-gentle-cloud-bemj5ec0-agent.compute.c-9.us-east-2.aws.neon.tech")!
        }
    }

    /// Where Neon Auth sends you after "Continue with Google" (or Apple, GitHub, Microsoft):
    /// server/authreturn. It's a trusted domain in that tier's Neon Auth, and it sends you back to
    /// the app (careerpilot://).
    var socialReturnURL: URL {
        switch self {
        case .production: URL(string: "https://br-red-recipe-beau1w1u-authreturn.compute.c-9.us-east-2.aws.neon.tech/return")!
        case .development: URL(string: "https://br-gentle-cloud-bemj5ec0-authreturn.compute.c-9.us-east-2.aws.neon.tech/return")!
        }
    }

    /// The "Continue with …" buttons on the sign-in screen. Only providers set up in that tier's
    /// Neon Auth can be listed (`neon neon-auth oauth-provider list`). None are shown for now (#236):
    /// Google only had Neon's shared development keys. Accounts need a password for now (#240), so
    /// their data key can be made at sign-in. To bring one back, add it here once the team has
    /// its own developer keys (Apple, GitHub and Microsoft need them too); the code for it is kept.
    var signInProviders: [SignInProvider] { [] }

    /// Keeps each tier's saved sign-in apart on the phone, so switching tiers never sends one
    /// tier's session to the other. Production keeps the original names, so nobody is signed out.
    func storageKey(_ name: String) -> String {
        self == .production ? name : "\(name)-\(rawValue)"
    }
}
