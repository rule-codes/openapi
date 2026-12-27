extension OpenAPI.Generator.Output {

    struct Steps {

        let names: [String]

        let root: String

        private var steps: [String: String] = [:]
    }
}

extension OpenAPI.Generator.Output.Steps {

    init(_ contracts: OpenAPI.Map<String>, of module: String, within limit: Int) {
        let entries = contracts.filter { $0.name == "Path" || $0.name.hasPrefix("Path.") }.map { (name: $0.name, size: $0.element.utf8.count) }
        let groups = OpenAPI.Generator.Output.grouped(entries, within: limit, by: \.size)
        names = zip(1..., groups.dropLast()).map { "\(module) Calls \($0.0)" } + [module]
        root = groups.count > 1 ? "\(module) Calls 1" : module
        for (name, group) in zip(names, groups) { for entry in group { steps[entry.name] = name } }
    }

    func step(_ name: String) -> String { steps[name] ?? root }

    func above(_ name: String) -> Set<String> {
        var above: Set<String> = []
        var name = name
        while steps[name] != nil, let parent = OpenAPI.Generator.Output.Placement.parent(name) {
            above.insert(step(parent))
            name = parent
        }
        return above
    }
}
