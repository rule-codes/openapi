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
        root = OpenAPI.Generator.Name.bare(namespace).filter { $0 != "." && $0 != " " } + "Contracts"
        guard let size = sizes["API"] else { return }
        var children: [String: [(name: String, element: Int)]] = [:]
        for area in sizes { if let parent = Self.parent(area.name) { children[parent, default: []].append(area) } }
        let whole = cut("API", size, children, limit)
        for name in whole.names { modules[name] = 0 }
        for (_, level) in Dictionary(grouping: units, by: \.level).sorted(by: { $0.key < $1.key }) {
            for group in OpenAPI.Generator.Output.grouped(level, within: limit, by: \.size) {
                count += 1
                for unit in group { for name in unit.names { modules[name] = count } }
            }
        }
    }

    private mutating func cut(
        _ name: String,
        _ size: Int,
        _ children: [String: [(name: String, element: Int)]],
        _ limit: Int
    ) -> Unit {
        let below = (children[name] ?? []).map { cut($0.name, $0.element, children, limit) }
        var unit = Unit(names: [name], size: size, level: below.lazy.map(\.level).max() ?? 0)
        let whole = OpenAPI.Generator.Output.total(([unit] + below).lazy.map(\.size))
        guard !below.isEmpty, whole > limit else {
            for child in below { unit.names += child.names }
            unit.size = whole
            return unit
        }
        units += below
        unit.level += 1
        return unit
    }

    func isNext(_ name: String, beneath area: String) -> Bool {
        var above = Self.parent(name)
        while let parent = above, parent != area {
            guard modules[parent] == modules[area] else { return false }
            above = Self.parent(parent)
        }
        return true
    }

    static func parent(_ name: String) -> String? {
        name.lastIndex(of: ".").map { String(name[..<$0]) }
    }
}

extension OpenAPI.Generator.Output.Placement {

    func holder(_ module: Int) -> String { OpenAPI.Generator.Name.quoted(module == 0 ? root : "\(root)\(module)") }

    func type(_ name: String, in module: Int) -> String {
        module == 0 ? "\(holder(0)).\(name)" : holder(module) + name.dropFirst("API".count)
    }

    func placed(_ text: some StringProtocol) -> (text: String, modules: Set<Int>) {
        let whole = "\(space).API"
        let pieces = text.split(separator: whole, omittingEmptySubsequences: false)
        var placed = pieces.prefix(1).joined()
        var used: Set<Int> = []
        for piece in pieces.dropFirst() {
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
