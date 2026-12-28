extension OpenAPI.Generator.Output {

    struct Layers {

        let space: String

        let names: [String]

        private var layers: [String: Int] = [:]

        let declarer: String?

        private let support: Set<String>
    }
}

extension OpenAPI.Generator.Output.Layers {

    init(_ types: OpenAPI.Map<String>, of namespace: String, declaredBy module: String? = nil, named last: String? = nil, within limit: Int) {
        space = namespace
        declarer = module
        support = OpenAPI.Generator.Scope.declared(in: types["Support"] ?? "")
        let entries = types.filter { $0.name.hasPrefix("Types.") }.map { (name: String($0.name.dropFirst("Types.".count)), text: $0.element) }
        let known = Set(entries.map(\.name))
        var graph: [String: Set<String>] = [:]
        var sizes: [String: Int] = [:]
        for entry in entries {
            graph[entry.name] = Self.named(entry.text, in: namespace).intersection(known)
            sizes[entry.name] = entry.text.utf8.count
        }
        let ordered = Self.ordered(entries.map(\.name), graph)
        let groups = OpenAPI.Generator.Output.grouped(ordered, within: limit) { circle in
            OpenAPI.Generator.Output.total(circle.compactMap { sizes[$0] })
        }
        for (number, group) in groups.enumerated() { for name in group.joined() { layers[name] = number } }
        let name = last ?? OpenAPI.Generator.Name.bare(namespace).split(separator: ".").joined(separator: " ") + " Types"
        names = zip(1..., groups.dropLast()).map { "\(name) \($0.0)" } + [name]
    }

    func layer(_ name: String) -> Int {
        name == "Failure" ? names.count - 1 : layers[name] ?? 0
    }

    func used(in text: some StringProtocol) -> Set<Int> {
        let named = Self.named(text, in: space)
        guard declarer == nil else { return Set(named.filter { layers[$0] != nil || $0 == "Failure" || support.contains($0) }.map(layer)) }
        guard isSpace(in: text) else { return [] }
        return Set(named.map(layer)).union([0])
    }

    func used(above text: some StringProtocol) -> Set<Int> {
        Set(Self.named(text, in: space).compactMap { $0 == "Failure" ? names.count - 1 : layers[$0] })
    }

    func isSpace(in text: some StringProtocol) -> Bool {
        text.contains("extension \(space) {") || !Self.named(text, in: space).isEmpty
    }

    private static func named(_ text: some StringProtocol, in space: String) -> Set<String> {
        var names: Set<String> = []
        for mention in OpenAPI.Generator.Mention.all(of: "\(space).", in: text) {
            if let before = mention.before, before.isLetter || before.isNumber || before == "_" || before == "." { continue }
            let name = mention.after.prefix { $0.isLetter || $0.isNumber || $0 == "_" }
            if !name.isEmpty { names.insert(String(name)) }
        }
        return names
    }
}

extension OpenAPI.Generator.Output.Layers {

    private static func ordered(_ names: [String], _ graph: [String: Set<String>]) -> [[String]] {
        var after: [String] = []
        var seen: Set<String> = []
        for name in names { visit(name, graph, &seen, &after) }
        var users: [String: Set<String>] = [:]
        for (name, used) in graph { for used in used { users[used, default: []].insert(name) } }
        var circles: [(first: String, circle: [String])] = []
        seen = []
        for name in after.reversed() {
            var circle: [String] = []
            visit(name, users, &seen, &circle)
            circle.sort()
            if let first = circle.first { circles.append((first, circle)) }
        }
        var levels: [String: Int] = [:]
        var leveled: [(level: Int, first: String, circle: [String])] = []
        for (first, circle) in circles.reversed() {
            let below = Set(circle.compactMap { graph[$0] }.joined()).subtracting(circle)
            let level = below.lazy.compactMap { levels[$0] }.max().map { $0 + 1 } ?? 0
            for name in circle { levels[name] = level }
            leveled.append((level, first, circle))
        }
        return leveled.sorted { ($0.level, $0.first) < ($1.level, $1.first) }.map(\.circle)
    }

    private static func visit(
        _ name: String,
        _ graph: [String: Set<String>],
        _ seen: inout Set<String>,
        _ after: inout [String]
    ) {
        guard seen.insert(name).inserted else { return }
        func node(_ name: String) -> (name: String, next: ArraySlice<String>) { (name, ArraySlice((graph[name] ?? []).sorted())) }
        var open = [node(name)]
        while var last = open.popLast() {
            guard let next = last.next.popFirst() else {
                after.append(last.name)
                continue
            }
            open.append(last)
            if seen.insert(next).inserted { open.append(node(next)) }
        }
    }
}
