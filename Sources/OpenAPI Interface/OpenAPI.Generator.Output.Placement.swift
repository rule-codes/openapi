extension OpenAPI.Generator.Output {

    struct Placement {

        let space: String

        let root: String

        private(set) var modules: [String: Int] = [:]

        private(set) var count = 0

        private var units: [Unit] = []
    }
}

extension OpenAPI.Generator.Output.Placement {

    static let call = 6_000

    init(_ sizes: OpenAPI.Map<Int>, of namespace: String, within limit: Int) {
        space = namespace
        root = namespace.filter { $0 != "." } + "Contracts"
        guard sizes["API"] != nil else { return }
        var children: [String: [String]] = [:]
        for name in sizes.names { if let parent = Self.parent(name) { children[parent, default: []].append(name) } }
        let whole = cut("API", sizes, children, limit)
        for name in whole.names { modules[name] = 0 }
        for level in 0..<whole.level {
            let units = units.filter { $0.level == level }
            let total = units.reduce(0) { $0 + $1.size }
            let share = total / max(1, (total + limit - 1) / limit)
            var held = 0
            count += 1
            for unit in units {
                if held > 0, held + unit.size / 2 > share {
                    count += 1
                    held = 0
                }
                held += unit.size
                for name in unit.names { modules[name] = count }
            }
        }
    }

    private mutating func cut(
        _ name: String,
        _ sizes: OpenAPI.Map<Int>,
        _ children: [String: [String]],
        _ limit: Int
    ) -> Unit {
        let below = (children[name] ?? []).map { cut($0, sizes, children, limit) }
        var unit = Unit(names: [name], size: sizes[name] ?? 0, level: below.map(\.level).max() ?? 0)
        guard !below.isEmpty, below.reduce(unit.size, { $0 + $1.size }) > limit else {
            for child in below {
                unit.names += child.names
                unit.size += child.size
            }
            return unit
        }
        units += below
        unit.level += 1
        return unit
    }

    static func parent(_ name: String) -> String? {
        name.lastIndex(of: ".").map { String(name[..<$0]) }
    }
}

extension OpenAPI.Generator.Output.Placement {

    func holder(_ module: Int) -> String { module == 0 ? root : "\(root)\(module)" }

    func type(_ name: String, in module: Int) -> String {
        module == 0 ? "\(root).\(name)" : holder(module) + name.dropFirst("API".count)
    }

    func placed(_ text: some StringProtocol) -> (text: String, modules: Set<Int>) {
        let whole = "\(space).API"
        var placed = ""
        var used: Set<Int> = []
        var pieces = text.split(separator: whole, omittingEmptySubsequences: false)[...]
        placed += pieces.popFirst() ?? ""
        for piece in pieces {
            guard placed.last.map({ Self.isWord($0) || $0 == "." }) != true, piece.first.map(Self.isWord) != true else {
                placed += whole + piece
                continue
            }
            var name = "API"
            var rest = Substring(piece)
            while rest.first == "." {
                let word = rest.dropFirst().prefix(while: Self.isWord)
                guard modules["\(name).\(word)"] != nil else { break }
                name += ".\(word)"
                rest = rest.dropFirst(word.count + 1)
            }
            let module = modules[name] ?? 0
            used.insert(module)
            placed += type(name, in: module) + rest
        }
        return (placed, used)
    }

    private static func isWord(_ character: Character) -> Bool { character.isLetter || character.isNumber || character == "_" }
}
