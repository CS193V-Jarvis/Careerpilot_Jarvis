import Foundation
import Observation
import Security
import CryptoKit

// Accounts: sign up, sign in, stay signed in, sign out. Accounts live in Neon Auth: production's
// by default, or development's when the app is started with -useDevelopment YES (AppEnvironment).
//
// How it works: signing in gives the app a session cookie. The app keeps it in the
// iPhone Keychain (the phone's safe place for passwords) and sends it with each request,
// so you stay signed in after closing the app. Sessions last 7 days and renew when used.

enum AuthConfig {
    /// The Neon Auth address for this tier (production unless -useDevelopment YES). It isn't a
    /// secret: every app that signs people in has to know it.
    static let baseURL = AppEnvironment.current.authBaseURL

    /// Neon Auth only accepts sign-ups and sign-outs that say which website they came from
    /// (the "Origin"), and it only accepts web addresses, not app names. An iPhone app has no
    /// website, so it uses localhost, which Neon Auth allows by default. If the team later turns
    /// localhost off or gets a real website, put that address here and add it with
    /// `neon neon-auth domain add https://...`.
    static let origin = "http://localhost"

    /// The shared demo account: test@example.com, password test1234. It's the only account that
    /// starts with Olivia's demo job search (a made-up student); every other account starts empty.
    static let demoEmail = "test@example.com"
    /// The demo account's password, shown on the sign-in screen. It's a demo, not a secret.
    static let demoPassword = "test1234"

    /// Neon Auth's shortest allowed password.
    static let minimumPasswordLength = 8
}

/// The signed-in person.
struct AuthUser: Codable, Equatable {
    let id: String
    var name: String
    var email: String
}

/// A problem signing in, written so it can be shown to the person as is.
struct AuthError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

@MainActor
@Observable
final class AuthModel {
    enum State: Equatable {
        /// Opening the app and checking a saved session.
        case checking
        case signedOut
        case signedIn(AuthUser)
    }

    private(set) var state: State = .checking

    var user: AuthUser? {
        if case .signedIn(let user) = state { return user }
        return nil
    }

    /// Run once when the app opens: if a session was saved, check it's still good.
    func restore() async {
        // iOS keeps Keychain items when an app is deleted, so a reinstalled app would sign the last
        // person straight back in. On the first launch after installing, start signed out instead.
        // (UserDefaults is wiped on delete, so this flag is missing exactly then.)
        let installedKey = "hasLaunchedSinceInstall"
        if !UserDefaults.standard.bool(forKey: installedKey) {
            Keychain.delete()
            SavedUser.delete()
            DataKey.deleteAll()
            await AuthToken.clear()
            UserDefaults.standard.set(true, forKey: installedKey)
        }
        guard let cookie = Keychain.read() else {
            state = .signedOut
            return
        }
        do {
            let (body, newCookie) = try await AuthAPI.send("get-session", method: "GET", cookie: cookie)
            if let newCookie { Keychain.save(newCookie) }
            if let user = body?.user {
                finishSignIn(user, cookie: nil)
            } else {
                // The session ended (expired or signed out on the server).
                forget()
            }
        } catch {
            // Offline or the server didn't answer: let them in with the account we
            // remember, like the app worked before accounts. It checks again next launch.
            if let saved = SavedUser.load() {
                state = .signedIn(saved)
            } else {
                forget()
            }
        }
    }

    func signIn(email: String, password: String) async throws {
        let (body, cookie) = try await AuthAPI.send("sign-in/email", json: [
            "email": email.trimmingCharacters(in: .whitespaces),
            "password": password,
        ])
        await makeDataKey(password: password, for: body?.user)
        try finishSignIn(from: body, cookie: cookie)
    }

    func signUp(name: String, email: String, password: String) async throws {
        let (body, cookie) = try await AuthAPI.send("sign-up/email", json: [
            "name": name.trimmingCharacters(in: .whitespaces),
            "email": email.trimmingCharacters(in: .whitespaces),
            "password": password,
        ])
        await makeDataKey(password: password, for: body?.user)
        try finishSignIn(from: body, cookie: cookie)
    }

    /// Makes the key that encrypts this account's saved data (DataEncryption.swift). Signing in
    /// is the only time the app has the password, so it's made now, before the data loads.
    private func makeDataKey(password: String, for user: AuthUser?) async {
        guard let user else { return }
        let userID = user.id
        let bytes = await Task.detached(priority: .userInitiated) {
            DataKey.derive(password: password, userID: userID).map { $0.withUnsafeBytes { Data($0) } }
        }.value
        if let bytes { DataKey.save(SymmetricKey(data: bytes), for: userID) }
    }

    func signOut() async {
        if let cookie = Keychain.read() {
            // Tell the server to end the session. If it can't be reached, the phone
            // still forgets the session, so the person is signed out here either way.
            _ = try? await AuthAPI.send("sign-out", json: [:], cookie: cookie)
        }
        forget()
    }

    private func finishSignIn(from body: AuthAPI.Body?, cookie: String?) throws {
        guard let user = body?.user, let cookie else {
            throw AuthError(message: "Signing in didn't finish. Try again.")
        }
        finishSignIn(user, cookie: cookie)
    }

    private func finishSignIn(_ user: AuthUser, cookie: String?) {
        if let cookie { Keychain.save(cookie) }
        SavedUser.save(user)
        state = .signedIn(user)
    }

    private func forget() {
        Keychain.delete()
        SavedUser.delete()
        DataKey.deleteAll()
        // The next person to sign in must never get this person's server token.
        Task { await AuthToken.clear() }
        state = .signedOut
    }
}

// MARK: - Tokens for the team's server

/// A short-lived token (it lasts 15 minutes) that proves who is signed in, for the team's
/// Neon Functions, like the jobs function. Made from the saved session.
///
/// The cached token belongs to one sign-in: it's only reused while the same session cookie is
/// signed in, and it's cleared on sign-out. (Before, a token cached for one person could be used
/// for the next person who signed in on the same phone, so they got the first person's data.)
enum AuthToken {
    private actor Cache {
        var token: String?
        /// The session cookie the token was made from.
        var cookie: String?
        var madeAt = Date.distantPast
        func store(_ value: String, for cookie: String) { token = value; self.cookie = cookie; madeAt = .now }
        func clear() { token = nil; cookie = nil; madeAt = .distantPast }
    }
    private static let cache = Cache()

    static func current() async throws -> String {
        guard let cookie = Keychain.read() else { throw AuthError(message: "Sign in first.") }
        let (cached, cachedCookie, madeAt) = await (cache.token, cache.cookie, cache.madeAt)
        if let cached, cachedCookie == cookie, Date.now.timeIntervalSince(madeAt) < 10 * 60 { return cached }
        let (body, _) = try await AuthAPI.send("token", method: "GET", cookie: cookie)
        guard let token = body?.token else { throw AuthError(message: "Sign in again to continue.") }
        await cache.store(token, for: cookie)
        return token
    }

    /// Forgets the cached token (on sign-out).
    static func clear() async {
        await cache.clear()
    }

    /// The account signed in on this phone right now, if any.
    static var signedInUserID: String? { SavedUser.load()?.id }
}

// MARK: - Talking to Neon Auth

private enum AuthAPI {
    /// The parts of Neon Auth's answers the app uses.
    struct Body: Decodable {
        var user: AuthUser?
        /// From the "token" endpoint: a short-lived sign-in token for the team's own server.
        var token: String?
        var code: String?
        var message: String?
    }

    /// Cookies are handled by hand (saved in the Keychain), so the phone's shared cookie jar is off.
    static let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.httpCookieStorage = nil
        config.httpShouldSetCookies = false
        config.timeoutIntervalForRequest = 20
        return URLSession(configuration: config)
    }()

    /// Sends one request. Returns the answer and, if the server sent one, a new session cookie.
    static func send(_ path: String, method: String = "POST", json: [String: String]? = nil,
                     cookie: String? = nil) async throws -> (Body?, String?) {
        var request = URLRequest(url: AuthConfig.baseURL.appending(path: path))
        request.httpMethod = method
        request.setValue(AuthConfig.origin, forHTTPHeaderField: "Origin")
        if let cookie { request.setValue(cookie, forHTTPHeaderField: "Cookie") }
        if let json {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: json)
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError where error.code == .notConnectedToInternet {
            throw AuthError(message: "You're offline. Connect to the internet and try again.")
        } catch {
            throw AuthError(message: "Couldn't reach the sign-in server. Try again in a moment.")
        }

        let http = response as? HTTPURLResponse
        // get-session answers "null" when nobody is signed in, which decodes to nil here.
        let body = try? JSONDecoder().decode(Body?.self, from: data)
        guard let http, (200..<300).contains(http.statusCode) else {
            throw AuthError(message: friendlyMessage(code: body?.code, fallback: body?.message,
                                                     status: http?.statusCode))
        }
        return (body, sessionCookie(from: http))
    }

    /// Finds the session cookie ("…session_token=…") in the server's answer.
    static func sessionCookie(from response: HTTPURLResponse) -> String? {
        var headers: [String: String] = [:]
        for (key, value) in response.allHeaderFields {
            if let key = key as? String, let value = value as? String { headers[key] = value }
        }
        let cookies = HTTPCookie.cookies(withResponseHeaderFields: headers, for: AuthConfig.baseURL)
        guard let cookie = cookies.first(where: { $0.name.hasSuffix("session_token") }),
              !cookie.value.isEmpty else { return nil }
        return "\(cookie.name)=\(cookie.value)"
    }

    static func friendlyMessage(code: String?, fallback: String?, status: Int?) -> String {
        switch code {
        case "INVALID_EMAIL_OR_PASSWORD":
            return "That email and password don't match. Check them and try again."
        case "USER_ALREADY_EXISTS", "USER_ALREADY_EXISTS_USE_ANOTHER_EMAIL":
            return "There's already an account with that email. Sign in instead."
        case "PASSWORD_TOO_SHORT":
            return "Your password needs at least \(AuthConfig.minimumPasswordLength) characters."
        case "PASSWORD_TOO_LONG":
            return "That password is too long. Try a shorter one."
        case "INVALID_EMAIL":
            return "That doesn't look like an email address."
        default:
            if let fallback, !fallback.isEmpty { return fallback }
            return "Something went wrong (error \(status ?? 0)). Try again."
        }
    }
}

// MARK: - Remembering the session on the phone

/// Keeps the session cookie in the iPhone Keychain.
private enum Keychain {
    /// Each tier keeps its own session (AppEnvironment.storageKey).
    static let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "CareerPilot",
        kSecAttrAccount as String: AppEnvironment.current.storageKey("neon-auth-session"),
    ]

    static func save(_ value: String) {
        delete()
        var item = query
        item[kSecValueData as String] = Data(value.utf8)
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(item as CFDictionary, nil)
    }

    static func read() -> String? {
        var search = query
        search[kSecReturnData as String] = true
        search[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        guard SecItemCopyMatching(search as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func delete() {
        SecItemDelete(query as CFDictionary)
    }
}

/// Remembers who is signed in (name and email, nothing secret), so the app can open offline.
private enum SavedUser {
    static let key = AppEnvironment.current.storageKey("signedInUser")

    static func save(_ user: AuthUser) {
        UserDefaults.standard.set(try? JSONEncoder().encode(user), forKey: key)
    }

    static func load() -> AuthUser? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(AuthUser.self, from: data)
    }

    static func delete() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}
