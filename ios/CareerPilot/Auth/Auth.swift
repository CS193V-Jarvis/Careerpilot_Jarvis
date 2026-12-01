import AuthenticationServices
import Foundation
import Observation
import SwiftUI // WebAuthenticationSession (Continue with Google) is SwiftUI's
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

    /// Where Neon Auth goes after connecting Google in Profile. It only allows localhost here; the app
    /// doesn't load it, it watches the account's sign-in methods instead (AuthModel.connect).
    static let linkedReturnURL = "http://localhost/linked"

    /// The shared demo account: test@example.com, password test1234. It's the only account that
    /// starts with Olivia's demo job search (a made-up student); every other account starts empty.
    static let demoEmail = "test@example.com"
    /// The demo account's password, shown on the sign-in screen. It's a demo, not a secret.
    static let demoPassword = "test1234"

    /// Neon Auth's shortest allowed password.
    static let minimumPasswordLength = 8

    /// The name Neon Auth keeps for every account. Your real name is part of your encrypted data
    /// (DataEncryption.swift), so the sign-in database never has it. Only your email stays there,
    /// because it's how you sign in.
    static let serverName = "Career Pilot user"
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
                let server = user.name == AuthConfig.serverName ? nil : user.name
                finishSignIn(user, cookie: nil, localName: server)
                // Signed in from before names were kept off the server: replace it there now.
                if server != nil { Task { await keepNameOffServer(user, cookie: newCookie ?? cookie) } }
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
        try finishSignIn(from: body, cookie: cookie, localName: nil)
    }

    func signUp(name: String, email: String, password: String) async throws {
        // Neon Auth gets a stand-in name; the real one stays on the phone and in the encrypted data.
        let (body, cookie) = try await AuthAPI.send("sign-up/email", json: [
            "name": AuthConfig.serverName,
            "email": email.trimmingCharacters(in: .whitespaces),
            "password": password,
        ])
        await makeDataKey(password: password, for: body?.user)
        try finishSignIn(from: body, cookie: cookie, localName: name.trimmingCharacters(in: .whitespaces))
    }

    /// Sends a 6-digit sign-in code to this email (Neon Auth's email one-time codes). Works for new
    /// and existing accounts. Accounts made this way have no password, so their data uses a data
    /// passcode, like Google accounts (UnlockDataView.swift).
    func sendEmailCode(to email: String) async throws {
        _ = try await AuthAPI.send("email-otp/send-verification-otp", json: [
            "email": email.trimmingCharacters(in: .whitespaces).lowercased(),
            "type": "sign-in",
        ])
    }

    /// Signs in with the code from the email.
    func signIn(email: String, code: String) async throws {
        let (body, cookie) = try await AuthAPI.send("sign-in/email-otp", json: [
            "email": email.trimmingCharacters(in: .whitespaces).lowercased(),
            "otp": code.filter(\.isNumber),
        ])
        guard let user = body?.user, let cookie else {
            throw AuthError(message: "That code didn't work. Check it, or send a new one.")
        }
        await keepNameOffServer(user, cookie: cookie)
        finishSignIn(user, cookie: cookie, localName: nil)
    }

    /// Makes the key that encrypts this account's saved data (DataEncryption.swift). Signing in
    /// is the only time the app has the password, so it's made now, before the data loads.
    private func makeDataKey(password: String, for user: AuthUser?) async {
        guard let user, let key = await DataKey.deriveInBackground(password: password, userID: user.id) else { return }
        DataKey.save(key, for: user.id)
    }

    /// "Continue with Google" (or Apple, GitHub, Microsoft), the way most apps do it: the provider's
    /// sign-in opens in Apple's sign-in window, then Neon Auth sends you to the authreturn function
    /// (server/authreturn), which sends you back here with a one-time verifier that's traded for a
    /// session. These accounts have no password, so their data is unlocked with a data passcode
    /// instead (UnlockDataView.swift).
    func signIn(with provider: SignInProvider, using web: WebAuthenticationSession) async throws {
        let (start, startResponse) = try await AuthAPI.request("sign-in/social", json: [
            "provider": provider.rawValue,
            "callbackURL": AppEnvironment.current.socialReturnURL.absoluteString,
            "disableRedirect": true,
        ])
        guard let link = (try? JSONDecoder().decode(AuthAPI.Body.self, from: start))?.url,
              let googleURL = URL(string: link) else {
            throw AuthError(message: "\(provider.name) sign-in didn't start. Try again.")
        }
        // Neon Auth checks these when the verifier comes back, so only this phone can finish. Without
        // them, a verifier would work on any phone, so stop rather than carry on (#224).
        let challenge = AuthAPI.cookies(from: startResponse, endingIn: ["session_challenge", "session_challange"])
        guard !challenge.isEmpty else {
            throw AuthError(message: "\(provider.name) sign-in didn't start. Try again.")
        }

        let returned: URL
        do {
            returned = try await web.authenticate(using: googleURL, callbackURLScheme: "careerpilot")
        } catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin {
            throw CancellationError()
        } catch {
            throw AuthError(message: "\(provider.name) sign-in didn't finish. Try again.")
        }
        let items = URLComponents(url: returned, resolvingAgainstBaseURL: false)?.queryItems ?? []
        guard let verifier = items.first(where: { $0.name == "neon_auth_session_verifier" })?.value else {
            throw AuthError(message: "\(provider.name) sign-in was cancelled or didn't work. Try again.")
        }

        let (data, response) = try await AuthAPI.request(
            "get-session", method: "GET",
            query: [URLQueryItem(name: "neon_auth_session_verifier", value: verifier)],
            cookie: challenge)
        let body = try? JSONDecoder().decode(AuthAPI.Body?.self, from: data)
        guard let user = body?.user, let cookie = AuthAPI.sessionCookie(from: response) else {
            throw AuthError(message: "Signing in with \(provider.name) didn't finish. Try again.")
        }
        // The provider gave Neon Auth your name and photo: keep your first name on the phone (for
        // a new account's profile), and replace them on the server.
        let firstName = user.name == AuthConfig.serverName ? nil : user.name.split(separator: " ").first.map(String.init)
        await keepNameOffServer(user, cookie: cookie)
        finishSignIn(user, cookie: cookie, localName: firstName)
    }

    /// Replaces the account's name (and any photo) in Neon Auth with the stand-in, so the sign-in
    /// database never holds real names. Best effort: if it fails, it's tried at the next sign-in.
    private func keepNameOffServer(_ user: AuthUser, cookie: String) async {
        guard user.name != AuthConfig.serverName else { return }
        _ = try? await AuthAPI.send("update-user", json: ["name": AuthConfig.serverName, "image": NSNull()],
                                    cookie: cookie)
    }

    /// The ways this account can sign in, like "credential" (email and password) and "google".
    /// Nil if it couldn't be checked.
    func signInMethods() async -> [String]? {
        guard let cookie = Keychain.read(),
              let answer = try? await AuthAPI.request("list-accounts", method: "GET", cookie: cookie) else { return nil }
        struct Linked: Decodable { let providerId: String?; let provider: String? }
        return (try? JSONDecoder().decode([Linked].self, from: answer.0))?.compactMap { $0.providerId ?? $0.provider }
    }

    /// Connects another way to sign in (like Google) to the account that's signed in now, from
    /// Profile (#150). Safer than joining accounts just because the emails match: you're already
    /// signed in, so only you can connect it. Neon Auth only connects a provider account with the
    /// same, verified email.
    ///
    /// How it finishes: Neon Auth only returns to localhost after connecting (it refuses the
    /// authreturn address here, unlike sign-in), and an app can't catch a localhost page. So while
    /// the window is open, the app checks the account's sign-in methods every 2 seconds and closes
    /// the window once the provider shows up. That list on the server is the only thing that counts.
    func connect(_ provider: SignInProvider, using web: WebAuthenticationSession) async throws {
        guard let user, user.email.lowercased() != AuthConfig.demoEmail, let cookie = Keychain.read() else {
            throw AuthError(message: "Sign in to your own account to connect \(provider.name).")
        }
        let (start, _) = try await AuthAPI.request("link-social", json: [
            "provider": provider.rawValue,
            "callbackURL": AuthConfig.linkedReturnURL,
            "disableRedirect": true,
        ], cookie: cookie)
        guard let link = (try? JSONDecoder().decode(AuthAPI.Body.self, from: start))?.url,
              let providerURL = URL(string: link) else {
            throw AuthError(message: "Connecting \(provider.name) didn't start. Try again.")
        }
        let window = WindowState()
        let windowTask = Task { @MainActor in
            do {
                _ = try await web.authenticate(using: providerURL, callbackURLScheme: "careerpilot")
            } catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin {
                window.cancelledByPerson = true
            } catch {}
            window.closed = true
        }
        let deadline = Date.now.addingTimeInterval(5 * 60)
        var connected = false
        while !window.closed && Date.now < deadline {
            try? await Task.sleep(for: .seconds(2))
            if let methods = await signInMethods(), methods.contains(provider.rawValue) {
                connected = true
                windowTask.cancel() // closes the window
                break
            }
        }
        if !connected { windowTask.cancel() }
        if !connected, let methods = await signInMethods(), methods.contains(provider.rawValue) { connected = true }
        guard connected else {
            if window.cancelledByPerson { throw CancellationError() }
            throw AuthError(message: "\(provider.name) wasn't connected. Use the \(provider.name) account with the same email as this one (\(user.email)).")
        }
    }

    /// Whether the connect window has closed, and whether the person closed it.
    @MainActor private final class WindowState {
        var closed = false
        var cancelledByPerson = false
    }

    /// Removes a way to sign in, like Google. Your password can't be removed: it's what unlocks your
    /// encrypted data on a new phone. Neither can your last way to sign in.
    func disconnect(_ providerID: String) async throws {
        guard providerID != "credential" else {
            throw AuthError(message: "Your password can't be removed: it unlocks your saved data.")
        }
        guard let cookie = Keychain.read() else { throw AuthError(message: "Sign in again to continue.") }
        guard let methods = await signInMethods() else {
            throw AuthError(message: "Couldn't check your sign-in methods. Try again.")
        }
        guard methods.count > 1 else {
            throw AuthError(message: "This is your only way to sign in, so it can't be removed.")
        }
        _ = try await AuthAPI.send("unlink-account", json: ["providerId": providerID], cookie: cookie)
    }

    /// For an account with a password but no key on this phone (signed in before encryption, or
    /// with Google): checks the password with Neon Auth, then makes the key from it.
    func unlockWithPassword(_ password: String) async throws {
        guard let user else { throw AuthError(message: "Sign in again to continue.") }
        let (body, cookie) = try await AuthAPI.send("sign-in/email", json: ["email": user.email, "password": password])
        guard body?.user?.id == user.id else { throw AuthError(message: "That password didn't work.") }
        if let cookie { Keychain.save(cookie) }
        guard let key = await DataKey.deriveInBackground(password: password, userID: user.id) else {
            throw AuthError(message: "Couldn't unlock your data. Try again.")
        }
        DataKey.save(key, for: user.id)
    }

    func signOut() async {
        if let cookie = Keychain.read() {
            // Tell the server to end the session. If it can't be reached, the phone
            // still forgets the session, so the person is signed out here either way.
            _ = try? await AuthAPI.send("sign-out", json: [:], cookie: cookie)
        }
        // The next person on this phone shouldn't get this account's reminders.
        await CheckInScheduler.clearAll()
        forget()
    }

    private func finishSignIn(from body: AuthAPI.Body?, cookie: String?, localName: String?) throws {
        guard let user = body?.user, let cookie else {
            throw AuthError(message: "Signing in didn't finish. Try again.")
        }
        finishSignIn(user, cookie: cookie, localName: localName)
        // Accounts made before names were kept off the server: replace it there too.
        Task { await keepNameOffServer(user, cookie: cookie) }
    }

    /// `localName`: the real name, kept on this phone only. Nil keeps the one this phone already
    /// knows for this account (or the server's, for accounts from before).
    private func finishSignIn(_ user: AuthUser, cookie: String?, localName: String?) {
        if let cookie { Keychain.save(cookie) }
        var local = user
        if let localName, !localName.isEmpty {
            local.name = localName
        } else if let known = SavedUser.load(), known.id == user.id, known.name != AuthConfig.serverName {
            local.name = known.name
        } else if user.name == AuthConfig.serverName {
            local.name = ""
        }
        SavedUser.save(local)
        state = .signedIn(local)
    }

    private func forget() {
        // Any way of being signed out (sign-out, an expired session): this account's reminders go too.
        Task { await CheckInScheduler.clearAll() }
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
        /// From "sign-in/social": the Google page to open.
        var url: String?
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
    static func send(_ path: String, method: String = "POST", json: [String: Any]? = nil,
                     cookie: String? = nil) async throws -> (Body?, String?) {
        let (data, http) = try await request(path, method: method, json: json, cookie: cookie)
        // get-session answers "null" when nobody is signed in, which decodes to nil here.
        let body = try? JSONDecoder().decode(Body?.self, from: data)
        return (body, sessionCookie(from: http))
    }

    /// Sends one request and returns the raw answer. Throws a readable error unless it's 2xx.
    static func request(_ path: String, method: String = "POST", json: [String: Any]? = nil,
                        query: [URLQueryItem] = [], cookie: String? = nil) async throws -> (Data, HTTPURLResponse) {
        var url = AuthConfig.baseURL.appending(path: path)
        if !query.isEmpty { url.append(queryItems: query) }
        var request = URLRequest(url: url)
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
        guard let http, (200..<300).contains(http.statusCode) else {
            let body = try? JSONDecoder().decode(Body?.self, from: data)
            throw AuthError(message: friendlyMessage(code: body?.code, fallback: body?.message,
                                                     status: http?.statusCode))
        }
        return (data, http)
    }

    /// The cookies whose names end in one of `suffixes`, as one "name=value; name=value" header.
    static func cookies(from response: HTTPURLResponse, endingIn suffixes: [String]) -> String {
        var headers: [String: String] = [:]
        for (key, value) in response.allHeaderFields {
            if let key = key as? String, let value = value as? String { headers[key] = value }
        }
        return HTTPCookie.cookies(withResponseHeaderFields: headers, for: AuthConfig.baseURL)
            .filter { cookie in suffixes.contains { cookie.name.hasSuffix($0) } }
            .map { "\($0.name)=\($0.value)" }
            .joined(separator: "; ")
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
        case "INVALID_OTP":
            return "That code didn't work. Check it, or send a new one."
        case "OTP_EXPIRED":
            return "That code has expired. Send a new one."
        case "TOO_MANY_ATTEMPTS":
            return "Too many tries. Send a new code."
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
