import CommonCrypto
import CryptoKit
import Foundation
import Security

// Per-user encryption of the data saved to your account (CloudSave.swift).
//
// The phone encrypts your data before it leaves, with a key only your password can make, so the
// server (and anyone who can read the database, including the team and Neon) only ever stores
// scrambled bytes. Every account has a different key.
//
// - Google accounts have no password, so they choose a data passcode instead, used the same way
//   (UnlockDataView.swift). Asked for once per phone, like an encrypted chat app's backup PIN.
// - The key: PBKDF2-HMAC-SHA256 of your password (or data passcode), 600,000 rounds (slow on purpose, so guessing
//   passwords is slow too), salted with your account id. Made when you sign in or sign up, the
//   only times the app has your password. The same password on another phone makes the same key,
//   so your data opens there too. The password itself is never stored or sent anywhere new.
// - Where the key is kept: the iPhone Keychain, on this device only, deleted when you sign out.
// - The encryption: AES-256-GCM, which also detects tampering. Your account id is bound in as
//   "additional data", so one account's saved copy can't be passed off as another's. The save time
//   is sealed inside the copy too (CloudCopy.swift), so an old copy can't be passed off as new.
//
// The trade-off: without the password there's no key. If password reset is added later (#62), a
// reset password can't open data saved with the old one; the app keeps the copy on the phone and
// saves it again with the new key.

enum DataKey {
    static let rounds: UInt32 = 600_000

    struct Missing: Error {}

    /// Makes your key from your password. Slow (about half a second), so call it off the main thread.
    static func derive(password: String, userID: String) -> SymmetricKey? {
        let salt = Array("CareerPilot data key v1:\(userID)".utf8)
        var key = [UInt8](repeating: 0, count: 32)
        let status = CCKeyDerivationPBKDF(
            CCPBKDFAlgorithm(kCCPBKDF2), password, password.utf8.count,
            salt, salt.count, CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), rounds,
            &key, key.count)
        guard status == Int32(kCCSuccess) else { return nil }
        return SymmetricKey(data: key)
    }

    /// The same, off the main thread, so the screen doesn't freeze while it works.
    static func deriveInBackground(password: String, userID: String) async -> SymmetricKey? {
        let bytes = await Task.detached(priority: .userInitiated) {
            DataKey.derive(password: password, userID: userID).map { $0.withUnsafeBytes { Data($0) } }
        }.value
        return bytes.map { SymmetricKey(data: $0) }
    }

    // MARK: Keychain

    /// Each tier keeps its own keys (AppEnvironment.storageKey).
    private static let service = AppEnvironment.current.storageKey("CareerPilot.dataKeys")

    private static func query(_ userID: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: userID]
    }

    static func save(_ key: SymmetricKey, for userID: String) {
        SecItemDelete(query(userID) as CFDictionary)
        var item = query(userID)
        item[kSecValueData as String] = key.withUnsafeBytes { Data($0) }
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(item as CFDictionary, nil)
    }

    static func read(for userID: String) -> SymmetricKey? {
        var search = query(userID)
        search[kSecReturnData as String] = true
        search[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        guard SecItemCopyMatching(search as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return SymmetricKey(data: data)
    }

    /// Forgets every account's key on this phone (sign-out, or the first launch after installing).
    static func deleteAll() {
        let all: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                  kSecAttrService as String: service]
        SecItemDelete(all as CFDictionary)
    }
}

/// What's stored on the server: { v: 1, alg: "AES-GCM", ct: base64(nonce + ciphertext + tag) }.
struct SealedData: Codable {
    let v: Int
    let alg: String
    let ct: String

    static func seal(_ plain: Data, key: SymmetricKey, userID: String) throws -> SealedData {
        let box = try AES.GCM.seal(plain, using: key, authenticating: Data(userID.utf8))
        guard let combined = box.combined else { throw CryptoKitError.incorrectParameterSize }
        return SealedData(v: 1, alg: "AES-GCM", ct: combined.base64EncodedString())
    }

    func open(key: SymmetricKey, userID: String) throws -> Data {
        guard v == 1, alg == "AES-GCM", let combined = Data(base64Encoded: ct) else {
            throw CryptoKitError.incorrectParameterSize
        }
        return try AES.GCM.open(AES.GCM.SealedBox(combined: combined), using: key,
                                authenticating: Data(userID.utf8))
    }
}
