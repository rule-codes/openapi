extension OpenAPI.Generator.Types {

    struct Case {

        let key: String

        let name: String
    }
}

extension OpenAPI.Generator.Types {

    mutating func named(_ entries: [Case], of type: String, avoiding clashes: Set<String>) -> [String] {
        let earlier = record.cases[type] ?? [:]
        var taken = clashes
        var names: [Int: String] = [:]
        for (index, entry) in entries.enumerated() {
            guard let name = earlier[entry.key], Name.isIdentifier(name), taken.insert(name).inserted else { continue }
            names[index] = name
        }
        let spelled = Set(entries.map(\.name))
        for isSpelledSo in [true, false] {
            for (index, entry) in entries.enumerated() where names[index] == nil && (entry.name == entry.key) == isSpelledSo {
                let isTaken = taken.contains(entry.name)
                let name = isTaken ? Name.Free(reserved: clashes, taken: taken.union(spelled))(entry.name) : entry.name
                taken.insert(name)
                names[index] = name
            }
        }
        let given = entries.indices.compactMap { names[$0] }
        cases[type] = zip(entries, given).reduce(into: [:]) { $0[$1.0.key] = $1.1 }
        return given
    }

    mutating func named(_ entry: Case, of type: String, avoiding clashes: Set<String>) -> String {
        let kept = record.cases[type]?[entry.key].flatMap { Name.isIdentifier($0) && !clashes.contains($0) ? $0 : nil }
        let name = kept ?? Name.Free(reserved: clashes)(entry.name)
        cases[type] = [entry.key: name]
        return name
    }

    mutating func keys(of members: [JSON_Schema]) throws(OpenAPI.Error) -> [String] {
        var keys: [String] = []
        for member in members {
            let key = try key(of: member)
            let count = keys.count { $0 == key || $0.hasPrefix("\(key) ") }
            keys.append(count == 0 ? key : "\(key) \(count + 1)")
        }
        return keys
    }

    private mutating func key(of schema: JSON_Schema) throws(OpenAPI.Error) -> String {
        if let target = OpenAPI.Generator.Schemas.reference(schema), let name = OpenAPI.Components.name(of: target, in: \.schemas) { return name }
        let shape = try schemas.shape(schema)
        switch shape.kind {
        case .object:
            let constants = try schemas.constants(schema).map { "\($0.name)=\($0.element.string ?? "\($0.element.bool == true)")" }
            return constants.isEmpty ? "object" : "object(\(constants.sorted().joined(separator: ",")))"

        case .string:
            if let values = shape.values { return values.count == 1 ? "string(\(values[0].string ?? ""))" : "string(enum)" }
            return shape.format.map { "string(\($0))" } ?? "string"

        case .array:
            guard let items = shape.items else { return "array" }
            return try key(of: items) + "[]"

        case .integer: return "integer"
        case .number: return "number"
        case .boolean: return "boolean"
        case .null, nil: return "any"
        }
    }
}
