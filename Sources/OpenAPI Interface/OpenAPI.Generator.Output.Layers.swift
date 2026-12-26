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

    init(_ types: OpenAPI.Map<String>, of namespace: String, declaredBy module: String? = nil, within limit: Int) {
        space = namespace
        declarer = module
        support = OpenAPI.Generator.Scope.declared(in: types["Support"] ?? "")
        let entries = types.filter { $0.name.hasPrefix("Types.") }.map { (name: String($0.name.dropFirst("Types.".count)), text: $0.element) }
        let known = Set(entries.map(\.name))
        var graph: [String: Set<String>] = [:]
        for entry in entries { graph[entry.name] = Self.named(entry.text, in: namespace).intersection(known) }
        let sizes = Dictionary(uniqueKeysWithValues: entries.map { ($0.name, $0.text.utf8.count) })
        let ordered = Self.ordered(entries.map(\.name), graph)
        let total = sizes.values.reduce(0, +)
        let share = total / max(1, (total + limit - 1) / limit)
        var count = 0
        var held = 0
        for circle in ordered {
            let size = circle.reduce(0) { $0 + (sizes[$1] ?? 0) }
            if held > 0, held + size / 2 > share {
                count += 1
                held = 0
            }
            held += size
            for name in circle { layers[name] = count }
        }
        let name = namespace.split(separator: ".").joined(separator: " ") + " Types"
        names = (0..<count).map { "\(name) \($0 + 1)" } + [name]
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
        for range in text.ranges(of: "\(space).") {
            if range.lowerBound > text.startIndex {
                let before = text[text.index(before: range.lowerBound)]
                if before.isLetter || before.isNumber || before == "_" || before == "." { continue }
            }
            let name = text[range.upperBound...].prefix { $0.isLetter || $0.isNumber || $0 == "_" }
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
        for name in names { for used in graph[name] ?? [] { users[used, default: []].insert(name) } }
        var circles: [[String]] = []
        seen = []
        for name in after.reversed() {
            var circle: [String] = []
            visit(name, users, &seen, &circle)
            if !circle.isEmpty { circles.append(circle.sorted()) }
        }
        var levels: [String: Int] = [:]
        var leveled: [(level: Int, circle: [String])] = []
        for circle in circles.reversed() {
            let below = Set(circle.flatMap { graph[$0] ?? [] }).subtracting(circle)
            let level = below.compactMap { levels[$0] }.max().map { $0 + 1 } ?? 0
            for name in circle { levels[name] = level }
            leveled.append((level, circle))
        }
        return leveled.sorted { ($0.level, $0.circle[0]) < ($1.level, $1.circle[0]) }.map(\.circle)
    }

    private static func visit(
        _ name: String,
        _ graph: [String: Set<String>],
        _ seen: inout Set<String>,
        _ after: inout [String]
    ) {
        guard seen.insert(name).inserted else { return }
        var open = [(name: name, next: (graph[name] ?? []).sorted()[...])]
        while var last = open.popLast() {
            guard let next = last.next.popFirst() else {
                after.append(last.name)
                continue
            }
            open.append(last)
            if seen.insert(next).inserted { open.append((next, (graph[next] ?? []).sorted()[...])) }
        }
    }
}
