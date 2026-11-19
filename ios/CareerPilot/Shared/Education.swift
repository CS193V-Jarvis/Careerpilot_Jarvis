import Foundation

/// Where someone is in school, if they are. Every part is optional: people who aren't in school,
/// are changing careers, are self-taught or are in a bootcamp all fit, and nothing needs a major.
struct Education: Codable, Equatable {
    enum Level: String, Codable, CaseIterable, Identifiable {
        case highSchool, communityCollege, undergrad, grad, bootcamp, notInSchool
        var id: String { rawValue }
        var name: String {
            switch self {
            case .highSchool: "High school"
            case .communityCollege: "Community college"
            case .undergrad: "Undergraduate"
            case .grad: "Graduate school"
            case .bootcamp: "Bootcamp or certificate"
            case .notInSchool: "Not in school"
            }
        }
    }

    var level: Level?
    /// School, college, bootcamp or program. Empty if it doesn't apply.
    var school = ""
    /// Major, program or focus, if they have one ("Undeclared" is fine too).
    var field = ""
    /// When they finish or finished, like "2028" or "May 2027". Empty if it doesn't apply.
    var graduation = ""

    var isEmpty: Bool { level == nil && school.isEmpty && field.isEmpty && graduation.isEmpty }

    /// One line for the Profile card, like "Undergraduate · Cognitive Science · Stanford · 2028".
    var summary: String {
        [level?.name, field, school, graduation].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
    }
}
