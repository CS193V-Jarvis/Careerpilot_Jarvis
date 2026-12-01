import Foundation

// Saving to the account: a copy of the app's data is kept in the team's Neon database by the
// "userdata" Neon Function (server/userdata), so it follows the account to another phone and comes
// back after reinstalling the app.
//
// How it works:
// - Every change is still saved on the phone first, so the app works offline.
// - A couple of seconds after a change, the app sends a copy to the account.
// - When the app opens (or comes back to the front), it asks for the account's copy and keeps
//   whichever is newer. A phone that was offline sends its changes when it's back online.
// - Only you can read or change your copy: the server knows who you are from your sign-in token.
// - It's encrypted on the phone with your own key before it's sent (DataEncryption.swift), so the
//   server only stores scrambled bytes.
// - The phone doesn't trust the server's copy blindly (CloudCopy.swift): the save time is sealed
//   inside the encrypted copy, so an old copy can't come back as new, and an unencrypted copy is
//   never used.
//
// Not saved to the account:
// - Data whose owner isn't the account signed in right now (and the demo data that tests and
//   previews use). Signing in again as the owner saves it again.
// - The city you typed for "near me" on Jobs. It stays on the phone.

enum CloudStatus: Equatable {
    case checking
    case saving
    case saved(Date)
    /// Couldn't reach the account (offline, or the server didn't answer). Saved on the phone.
    case offline
    /// The server's rate limit was reached (see server/shared/rateLimit.ts). Saved on the phone;
    /// it sends the latest copy on the next change or when the app opens again.
    case paused
    /// Not saving to the account: the data's owner isn't the one signed in (or it's test data).
    case phoneOnly
    /// No key on this phone to encrypt with (signed in before encryption was added). Saved on the
    /// phone; the app signs out so signing in again makes the key (#242).
    case locked
}

/// The server answered 429 Too Many Requests: this account (or everyone) hit a rate limit.
struct TooManyRequests: Error {}

/// Throws TooManyRequests for a 429, and URLError for anything else that isn't 200.
func checkStatus(_ response: URLResponse) throws {
    let status = (response as? HTTPURLResponse)?.statusCode
    if status == 429 { throw TooManyRequests() }
    guard status == 200 else { throw URLError(.badServerResponse) }
}

enum CloudSave {
    /// The userdata function for this tier (AppEnvironment).
    static let url = AppEnvironment.current.userDataURL

    /// The account's copy, when it was saved, and whether it should be saved again in the current
    /// format. Nil if there's nothing saved yet, or nothing this phone trusts (CloudCopy.swift).
    /// The account's copy is locked with a key this password doesn't make: it was saved with the
    /// password from before a reset (#62), and can't ever be opened again.
    struct CantOpen: Error {}

    static func load(userID: String) async throws -> (CareerStore.Snapshot, Date, Bool)? {
        guard let key = DataKey.read(for: userID) else { throw DataKey.Missing() }
        var request = URLRequest(url: url)
        let token = try await AuthToken.current()
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 20
        let (data, response) = try await URLSession.shared.data(for: request)
        try checkStatus(response)
        let body = try JSONDecoder().decode(Download.self, from: data)
        guard let stored = body.data, let text = body.savedAt, let serverSavedAt = date(text) else { return nil }
        guard case .sealed(let sealed) = stored else { return nil } // never use an unencrypted copy
        let plain: Data
        do {
            plain = try sealed.open(key: key, userID: userID)
        } catch {
            // Locked with a different key: saved before a password reset (#62).
            throw CantOpen()
        }
        let copy = try JSONDecoder().decode(Dated<CareerStore.Snapshot>.self, from: plain)
        let verdict = CloudCopy.verdict(encrypted: true, sealedAt: copy.sealedAt, serverSavedAt: serverSavedAt,
                                        seenSealedTimes: CloudCopy.seenSealedTimes(for: userID))
        switch verdict {
        case .use(let savedAt, let resave):
            if !resave { CloudCopy.rememberSealedTimes(for: userID) }
            return (copy.value, savedAt, resave)
        case .ignore:
            return nil
        }
    }

    /// Sends a copy to the account. The server ignores it if it already has a newer one.
    static func save(_ snapshot: CareerStore.Snapshot, savedAt: Date, userID: String) async throws {
        guard let key = DataKey.read(for: userID) else { throw DataKey.Missing() }
        // The save time goes inside the encrypted copy too, where the server can't change it.
        let sealed = try SealedData.seal(try JSONEncoder().encode(Dated(snapshot, sealedAt: savedAt)), key: key, userID: userID)
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        let token = try await AuthToken.current()
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 20
        request.httpBody = try JSONEncoder().encode(Upload(data: sealed, savedAt: format(savedAt)))
        let (_, response) = try await URLSession.shared.data(for: request)
        try checkStatus(response)
        CloudCopy.rememberSealedTimes(for: userID)
    }

    private struct Upload: Encodable {
        let data: SealedData
        let savedAt: String
    }

    private struct Download: Decodable {
        let data: Stored?
        let savedAt: String?
    }

    /// An encrypted copy, or anything else (which the phone never uses).
    private enum Stored: Decodable {
        case sealed(SealedData)
        case unencrypted

        init(from decoder: Decoder) throws {
            self = (try? SealedData(from: decoder)).map(Stored.sealed) ?? .unencrypted
        }
    }

    private static func format(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: date)
    }

    private static func date(_ text: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: text) ?? ISO8601DateFormatter().date(from: text)
    }
}

extension CareerStore {
    /// Is this account's data saved to the account at all? Only while its owner is the one signed
    /// in, so a save still waiting after sign-out never goes to the next person's account.
    private var savesToAccount: Bool {
        !isDemoAccount && ownerID != nil && ownerID == AuthToken.signedInUserID
    }

    /// Sends a copy a couple of seconds after the last change, so typing doesn't send one per letter.
    func scheduleUpload() {
        guard savesToAccount else { return }
        uploadTask?.cancel()
        uploadTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            await self?.uploadNow()
        }
    }

    /// Sends a copy right away (also used when the app goes to the background).
    func uploadNow() async {
        guard savesToAccount, savedAt > .distantPast else { return }
        var copy = snapshot()
        copy.jobsNear = nil // stays on the phone
        cloudStatus = .saving
        do {
            try await CloudSave.save(copy, savedAt: savedAt, userID: ownerID ?? "")
            cloudStatus = .saved(.now)
        } catch is DataKey.Missing {
            cloudStatus = .locked
        } catch is TooManyRequests {
            cloudStatus = .paused
        } catch {
            cloudStatus = .offline
        }
    }

    /// Gets the account's copy and keeps whichever is newer: the phone's or the account's.
    func syncWithAccount() async {
        guard savesToAccount else {
            cloudStatus = .phoneOnly
            return
        }
        if cloudStatus != .saving { cloudStatus = .checking }
        do {
            let found = try await CloudSave.load(userID: ownerID ?? "")
            if let found, found.1 > savedAt {
                // The account's copy is newer: use it, keeping this phone's "near me" city.
                let near = jobsNear
                ignoreNextChange = true // this isn't a new change to send back
                apply(found.0)
                jobsNear = near
                // A copy in the older format is saved again now, with its time sealed in. (It needs a
                // newer time, or the server would keep the old one.)
                savedAt = found.2 ? .now : found.1
                save(markChanged: false)
                if found.2 {
                    await uploadNow()
                } else {
                    cloudStatus = .saved(.now)
                }
            } else if savedAt > .distantPast {
                // This phone's copy is newer (or the account has none yet): send it.
                await uploadNow()
            } else {
                cloudStatus = .saved(.now)
            }
        } catch is CloudSave.CantOpen {
            // Saved with the old password, before "Forgot password" (#62). No key can open it now, so
            // this phone's copy is saved again with the new key, replacing it. (On a phone that never
            // had this account's data, that's a fresh start; the reset screen says so.)
            savedAt = .now
            save(markChanged: false)
            await uploadNow()
        } catch is DataKey.Missing {
            cloudStatus = .locked
        } catch is TooManyRequests {
            cloudStatus = .paused
        } catch {
            cloudStatus = .offline
        }
    }
}
