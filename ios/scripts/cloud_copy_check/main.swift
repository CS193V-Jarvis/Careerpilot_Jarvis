import Foundation

// Checks for CloudCopy.swift (#221): which account copy the phone trusts. Run: npm run cloudcopy:check
// (CloudSave.swift itself needs CryptoKit and the network, so the decisions live in CloudCopy.swift.)

var failures = 0
func check(_ ok: Bool, _ name: String) {
    print(ok ? "ok   \(name)" : "FAIL \(name)")
    if !ok { failures += 1 }
}

let server = Date(timeIntervalSince1970: 2_000_000_000)
let sealed = Date(timeIntervalSince1970: 1_900_000_000)

// Unencrypted copies are never used, whatever else is true.
check(CloudCopy.verdict(encrypted: false, sealedAt: nil, serverSavedAt: server, seenSealedTimes: false) == .ignore,
      "an unencrypted copy is ignored")
check(CloudCopy.verdict(encrypted: false, sealedAt: sealed, serverSavedAt: server, seenSealedTimes: true) == .ignore,
      "an unencrypted copy is ignored even with a sealed time")

// The sealed time wins over the server's.
check(CloudCopy.verdict(encrypted: true, sealedAt: sealed, serverSavedAt: server, seenSealedTimes: false) == .use(sealed, resave: false),
      "the sealed time is used, not the server's")
check(CloudCopy.verdict(encrypted: true, sealedAt: sealed, serverSavedAt: server, seenSealedTimes: true) == .use(sealed, resave: false),
      "a sealed copy is used after sealed times are seen")

// Older-style copies: once, then never.
check(CloudCopy.verdict(encrypted: true, sealedAt: nil, serverSavedAt: server, seenSealedTimes: false) == .use(server, resave: true),
      "an older-style copy is used once and saved again")
check(CloudCopy.verdict(encrypted: true, sealedAt: nil, serverSavedAt: server, seenSealedTimes: true) == .ignore,
      "an older-style copy is ignored once sealed times are seen")

// Remembering is per account.
let defaults = UserDefaults(suiteName: "cloud_copy_check")!
defaults.removePersistentDomain(forName: "cloud_copy_check")
check(!CloudCopy.seenSealedTimes(for: "a", in: defaults), "nothing remembered at first")
CloudCopy.rememberSealedTimes(for: "a", in: defaults)
check(CloudCopy.seenSealedTimes(for: "a", in: defaults), "remembered for that account")
check(!CloudCopy.seenSealedTimes(for: "b", in: defaults), "not for another account")
defaults.removePersistentDomain(forName: "cloud_copy_check")

// Dated: the sealed time rides along as one extra field.
struct Sample: Codable, Equatable { var name: String?; var count: Int? }
let value = Sample(name: "Sam", count: 3)
let at = Date(timeIntervalSince1970: 1_800_000_123.5)
let encoded = try! JSONEncoder().encode(Dated(value, sealedAt: at))
let back = try! JSONDecoder().decode(Dated<Sample>.self, from: encoded)
check(back.value == value && back.sealedAt == at, "Dated round-trips the value and the time")
check(try! JSONDecoder().decode(Sample.self, from: encoded) == value, "an older app reads a Dated copy as the plain value")
let old = try! JSONEncoder().encode(value)
let oldBack = try! JSONDecoder().decode(Dated<Sample>.self, from: old)
check(oldBack.value == value && oldBack.sealedAt == nil, "an older-style copy reads with no sealed time")
let keys = (try! JSONSerialization.jsonObject(with: encoded) as! [String: Any]).keys.sorted()
check(keys == ["count", "name", "sealedAt"], "the value's fields stay at the top level")

print(failures == 0 ? "All cloud copy checks passed." : "\(failures) cloud copy check(s) failed.")
exit(failures == 0 ? 0 : 1)
