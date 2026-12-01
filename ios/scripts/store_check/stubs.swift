import Foundation

// Stand-ins for app types the store mentions but these checks don't use (the real ones need UIKit
// or the network). Only for `npm run store:check`; the app uses the real ones.
struct RoleFilters: Codable, Equatable {}
struct NearPlace: Codable, Equatable {}
struct SavedAppearance: Codable, Equatable { func applyToPhone() {} }
enum CloudStatus { case checking, saving, saved, offline, paused, locked, phoneOnly }
struct JobPosting { let id: String; let company: String; let title: String; let url: URL; let location: String; var applyBy: Date? = nil }
