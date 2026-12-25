extension OpenAPI.Generator.Output {

    struct Steps {

        let names: [String]

        private var steps: [String: Int] = [:]
    }
}

extension OpenAPI.Generator.Output.Steps {

    init(_ contracts: OpenAPI.Map<String>, of module: String, within limit: Int) {
        let entries = contracts.filter { $0.name == "Path" || $0.name.hasPrefix("Path.") }.map { (name: $0.name, size: $0.element.utf8.count) }
        let total = entries.reduce(0) { $0 + $1.size }
        let share = total / max(1, (total + limit - 1) / limit)
        var count = 0
        var held = 0
        for entry in entries {
            if held > 0, held + entry.size / 2 > share {
                count += 1
                held = 0
            }
            held += entry.size
            steps[entry.name] = count
        }
        names = (0..<count).map { "\(module) Calls \($0 + 1)" } + [module]
    }

    func step(_ name: String) -> Int { steps[name] ?? 0 }

    func above(_ name: String) -> Set<Int> {
        var above: Set<Int> = []
        var name = name
        while steps[name] != nil, let parent = OpenAPI.Generator.Output.Placement.parent(name) {
            above.insert(step(parent))
            name = parent
        }
        return above
    }
}
