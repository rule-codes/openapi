import JSON_Schema

extension OpenAPI.Generator.Shape {

    static func restated(_ held: JSON_Schema, by later: JSON_Schema) -> JSON_Schema {
        guard held != later, case .object(let first) = held, case .object(let second) = later, !replaces(second.keywords),
            adds(second.keywords, to: first.keywords), !holds(second.keywords, held)
        else { return later }
        guard !replaces(first.keywords) else { return held }
        let structures = second.keywords.contains { $0.name == "allOf" || $0.name == "properties" || $0.name == "items" }
        guard !structures else { return .object(JSON_Schema.Object([.allOf([held, later])])) }
        let replaced = Set(second.keywords.map(\.name))
        return .object(JSON_Schema.Object(first.keywords.filter { !replaced.contains($0.name) } + second.keywords))
    }

    private static func holds(_ keywords: [JSON_Schema.Keyword], _ held: JSON_Schema) -> Bool {
        keywords.contains { keyword in
            if case .allOf(let parts) = keyword { parts.contains(held) } else { false }
        }
    }

    private static func replaces(_ keywords: [JSON_Schema.Keyword]) -> Bool {
        keywords.contains { keyword in
            switch keyword {
            case .ref, .anyOf, .oneOf: true
            default: false
            }
        }
    }

    private static func adds(_ later: [JSON_Schema.Keyword], to held: [JSON_Schema.Keyword]) -> Bool {
        guard let type = later.first(where: { $0.name == "type" }) else { return true }
        return (type == .type(.one(.object)) || type == .type(.one(.array))) && held.contains(type)
    }
}
