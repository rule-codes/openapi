extension OpenAPI.Generator {
    struct PartPattern {
        let literals: [String]

        init?(_ name: String) {
            var literals: [String] = [""]
            var inside = false
            var placeholders = 0
            for character in name {
                switch character {
                case "{" where !inside:
                    inside = true
                    placeholders += 1
                    literals.append("")

                case "}" where inside:
                    inside = false

                default:
                    if !inside { literals[literals.endIndex - 1].append(character) }
                }
            }
            guard placeholders > 0, !inside else { return nil }
            self.literals = literals
        }
    }
}

extension OpenAPI.Generator.PartPattern {
    var weight: Int { literals.reduce(0) { $0 + $1.count } }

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
