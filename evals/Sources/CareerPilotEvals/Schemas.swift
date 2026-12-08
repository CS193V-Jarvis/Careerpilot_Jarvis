import Foundation
import FoundationModels

// The app describes what the model fills in with @Generable structs in AIPrompts.swift. That macro
// needs Xcode, so this reads those structs as text and builds the same schema with
// DynamicGenerationSchema: same type names, property names, descriptions and limits.

enum Schemas {
    struct Property {
        let name: String
        let type: String          // "String", "Int", "[String]", "[GeneratedPick]"
        let description: String
        let constraint: String?   // ".count(3)", ".range(1...15)", ".maximumCount(3)"
    }

    /// Struct name → its properties, in order.
    static let structs: [String: [Property]] = {
        // The app's prompts: AIPrompts.swift (shared with the cloud AI) and OnPhonePrompts.swift (Apple only).
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let source = ["AIPrompts.swift", "OnPhonePrompts.swift", "JobAgentPrompts.swift"].map { name -> String in
            let file = folder.appendingPathComponent(name)
            guard let text = try? String(contentsOf: file, encoding: .utf8) else { fatalError("Couldn't read \(file.path)") }
            return text
        }.joined(separator: "\n")
        var result: [String: [Property]] = [:]
        let structPattern = try! NSRegularExpression(pattern: #"@Generable\s*\n\s*struct (\w+) \{(.*?)\n\}"#, options: .dotMatchesLineSeparators)
        let propPattern = try! NSRegularExpression(pattern: #"@Guide\(description: "((?:[^"\\]|\\.)*)"(?:, (.+?))?\)\s*\n\s*var (\w+): (\[?\w+\]?)"#)
        let ns = source as NSString
        for match in structPattern.matches(in: source, range: NSRange(location: 0, length: ns.length)) {
            let name = ns.substring(with: match.range(at: 1))
            let body = ns.substring(with: match.range(at: 2))
            let nb = body as NSString
            result[name] = propPattern.matches(in: body, range: NSRange(location: 0, length: nb.length)).map { m in
                Property(name: nb.substring(with: m.range(at: 3)),
                         type: nb.substring(with: m.range(at: 4)),
                         description: nb.substring(with: m.range(at: 1)).replacingOccurrences(of: #"\""#, with: "\""),
                         constraint: m.range(at: 2).location == NSNotFound ? nil : nb.substring(with: m.range(at: 2)))
            }
        }
        if result.isEmpty { fatalError("Found no @Generable structs in AIPrompts.swift") }
        return result
    }()

    static func schema(_ root: String) throws -> GenerationSchema {
        guard structs[root] != nil else { fatalError("No @Generable struct named \(root) in the prompt files") }
        // Only the structs this answer uses, like the app's @Generable (more would crowd the model's context).
        var used: [String] = [], queue = [root]
        while let name = queue.popLast() {
            for prop in structs[name] ?? [] {
                let t = prop.type.trimmingCharacters(in: CharacterSet(charactersIn: "[]"))
                if structs[t] != nil, t != root, !used.contains(t) { used.append(t); queue.append(t) }
            }
        }
        let deps = used.map { dynamic($0) }
        return try GenerationSchema(root: dynamic(root), dependencies: deps)
    }

    private static func ints(_ text: String) -> [Int] {
        text.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
    }

    private static func dynamic(_ name: String) -> DynamicGenerationSchema {
        DynamicGenerationSchema(name: name, properties: structs[name]!.map { prop in
            DynamicGenerationSchema.Property(name: prop.name, description: prop.description, schema: schema(for: prop))
        })
    }

    private static func schema(for prop: Property) -> DynamicGenerationSchema {
        let numbers = prop.constraint.map(ints) ?? []
        if prop.type.hasPrefix("[") {
            let element = String(prop.type.dropFirst().dropLast())
            let item = element == "String" ? DynamicGenerationSchema(type: String.self)
                : element == "Int" ? DynamicGenerationSchema(type: Int.self)
                : DynamicGenerationSchema(referenceTo: element)
            switch prop.constraint {
            case let c? where c.hasPrefix(".count"):
                return DynamicGenerationSchema(arrayOf: item, minimumElements: numbers[0], maximumElements: numbers[0])
            case let c? where c.hasPrefix(".maximumCount"):
                return DynamicGenerationSchema(arrayOf: item, minimumElements: nil, maximumElements: numbers[0])
            default:
                return DynamicGenerationSchema(arrayOf: item)
            }
        }
        if prop.type == "Int" {
            if let c = prop.constraint, c.hasPrefix(".range"), numbers.count == 2 {
                return DynamicGenerationSchema(type: Int.self, guides: [.range(numbers[0]...numbers[1])])
            }
            return DynamicGenerationSchema(type: Int.self)
        }
        return DynamicGenerationSchema(type: String.self)
    }
}
