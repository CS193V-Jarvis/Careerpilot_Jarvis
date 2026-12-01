import Foundation

// Which account copy the phone trusts (CloudSave.swift, #221).
//
// The server can't read your data, but it does choose which copy to send back and says when it was
// saved. So the phone doesn't take the server's word for either:
// - The save time is sealed inside the encrypted copy ("sealedAt"), where the server can't change
//   it. The phone uses that time, not the server's, so an old copy sent back with a new date is
//   seen as old and ignored.
// - An unencrypted copy is never used. The server has refused them since encryption was added, so
//   one turning up means someone wrote it to the database directly.
// - Copies sealed before "sealedAt" was added (no sealed time) are read once per account on this
//   phone and saved again with a sealed time. After this phone has seen a copy with a sealed time,
//   it ignores older-style copies for that account.

enum CloudCopy {
    /// What to do with the account's copy.
    enum Verdict: Equatable {
        /// Use it, as saved at this time. `resave`: save it again in the current format.
        case use(Date, resave: Bool)
        /// Don't use it. The phone keeps its own copy and sends that instead.
        case ignore
    }

    /// - sealedAt: the save time inside the encrypted copy, or nil for an older-style copy.
    /// - serverSavedAt: the time the server says it was saved.
    /// - seenSealedTimes: whether this phone has already seen a copy with a sealed time for this account.
    static func verdict(encrypted: Bool, sealedAt: Date?, serverSavedAt: Date, seenSealedTimes: Bool) -> Verdict {
        guard encrypted else { return .ignore }
        if let sealedAt { return .use(sealedAt, resave: false) }
        return seenSealedTimes ? .ignore : .use(serverSavedAt, resave: true)
    }

    // MARK: Remembering, per account, that sealed times are in use

    private static func key(_ userID: String) -> String {
        AppEnvironment.current.storageKey("CareerPilot.sealedTimes.\(userID)")
    }

    static func seenSealedTimes(for userID: String, in defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: key(userID))
    }

    static func rememberSealedTimes(for userID: String, in defaults: UserDefaults = .standard) {
        defaults.set(true, forKey: key(userID))
    }
}

/// A value plus the time it was saved, encoded as the value's own fields with one more,
/// "sealedAt" (seconds since 1970). Older app versions read it as a plain value and ignore the extra
/// field, so a copy saved by this version still opens on a phone that hasn't updated.
struct Dated<Value: Codable>: Codable {
    let value: Value
    let sealedAt: Date?

    private enum Keys: String, CodingKey { case sealedAt }

    init(_ value: Value, sealedAt: Date?) {
        self.value = value
        self.sealedAt = sealedAt
    }

    init(from decoder: Decoder) throws {
        value = try Value(from: decoder)
        let seconds = try decoder.container(keyedBy: Keys.self).decodeIfPresent(Double.self, forKey: .sealedAt)
        sealedAt = seconds.map { Date(timeIntervalSince1970: $0) }
    }

    func encode(to encoder: Encoder) throws {
        try value.encode(to: encoder)
        var container = encoder.container(keyedBy: Keys.self)
        try container.encodeIfPresent(sealedAt?.timeIntervalSince1970, forKey: .sealedAt)
    }
}
