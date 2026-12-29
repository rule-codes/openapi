extension OpenAPI.Generator {
    struct PartPattern {
        let literals: [String]

        init?(_ name: String) {
            var literals: [String] = []
            var literal = ""
            var inside = false
            for character in name {
                switch character {
                case "{" where !inside:
                    inside = true
                    literals.append(literal)
                    literal = ""

                case "}" where inside:
                    inside = false

                default:
                    if !inside { literal.append(character) }
                }
            }
            guard !literals.isEmpty, !inside else { return nil }
            self.literals = literals + [literal]
        }
    }
}

extension OpenAPI.Generator.PartPattern {
    var weight: Int { literals.joined().count }

    func condition(on name: String) -> String {
        var tests: [String] = []
        if let first = literals.first, !first.isEmpty { tests.append("\(name).hasPrefix(\(OpenAPI.Generator.Name.literal(first)))") }
        for middle in literals.dropFirst().dropLast() where middle.count > 1 {
            tests.append("\(name).contains(\(OpenAPI.Generator.Name.literal(middle)))")
        }
        if let last = literals.last, !last.isEmpty { tests.append("\(name).hasSuffix(\(OpenAPI.Generator.Name.literal(last)))") }
        return tests.isEmpty ? "!\(name).isEmpty" : tests.joined(separator: " && ")
    }
}
