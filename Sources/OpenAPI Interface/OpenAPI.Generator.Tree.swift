extension OpenAPI.Generator {

    struct Tree {

        private(set) var routes: [Route] = []

        private(set) var words: [String] = []

        private(set) var children: [String: Tree] = [:]
    }
}

extension OpenAPI.Generator.Tree {

    typealias Route = OpenAPI.Generator.Route

    mutating func insert(_ route: Route, at place: ArraySlice<String>) {
        guard let word = place.first else {
            routes.append(route)
            return
        }
        if children[word] == nil { words.append(word) }
        children[word, default: Self()].insert(route, at: place.dropFirst())
    }
}

extension OpenAPI.Generator.Tree {

    init(
        _ profile: OpenAPI.Generator.Profile,
        _ schemas: inout OpenAPI.Generator.Schemas,
        gaps: inout [OpenAPI.Generator.Gap]
    ) throws(OpenAPI.Error) {
        self.init()
        guard let paths = schemas.document.paths else { return }
        var places: [(path: OpenAPI.Path, address: OpenAPI.Generator.Address, words: [Route.Word], item: OpenAPI.Item)] = []
        for (text, item) in paths.items {
            if let reference = item.reference { throw .unresolved(reference) }
            let address = OpenAPI.Generator.Address(text)
            guard let path = address.template.path else { continue }
            let segments = try Self.place(of: item, at: path).segments
            let kind: OpenAPI.Generator.Gap.Kind
            if let dropped = profile.dropped(from: segments) {
                if let words = profile.spelling.words(segments.dropFirst(dropped)) {
                    places.append((path, address, words, item))
                    continue
                }
                kind = .path
            } else {
                kind = .outside
            }
            for method in Self.methods where item.operations[method] != nil {
                gaps.append(OpenAPI.Generator.Gap(operation: Route.key(method, text), kind: kind))
            }
        }
        var routes: [Route] = []
        var variants: [Route] = []
        let below = Below(paths, places.map(\.words))
        for (path, address, words, item) in places.filter({ !$0.address.query.isEmpty }) + places.filter({ $0.address.query.isEmpty }) {
            for method in Self.methods {
                guard let operation = item.operations[method] else { continue }
                let route = try Route(operation, method, path, address, words, item, below, profile, &schemas)
                let sent = try route.sent(profile, &schemas)
                routes.append(sent.main)
                variants += sent.others
            }
        }
        routes += variants
        let runs = Set(routes.filter { $0.name == "callAsFunction" }.map(\.place))
        for var route in Self.ordered(routes) {
            route.yield(beside: runs)
            insert(route, at: route.place[...])
        }
    }

    private static func ordered(_ routes: [Route]) -> [Route] {
        let groups = Dictionary(grouping: routes, by: \.bare).filter { hides($0.value) }
        guard !groups.isEmpty else { return routes }
        var waiting = groups.mapValues { group in
            ArraySlice(group.enumerated().sorted { ($1.element.demands, $0.offset) < ($0.element.demands, $1.offset) }.map(\.element))
        }
        return routes.map { waiting[$0.bare]?.popFirst() ?? $0 }
    }

    private static func hides(_ group: [Route]) -> Bool {
        guard !group.contains(where: { $0.address.mark != nil }) else { return true }
        let queries = group.map { Set($0.address.query.map { "\($0.name)=\($0.value)" }) }
        return queries.contains { fewer in !fewer.isEmpty && queries.contains { fewer.isStrictSubset(of: $0) } }
    }

    static let acting: [OpenAPI.Method] = [.get, .post, .put, .patch, .delete, .query]

    static let describing: [OpenAPI.Method] = [.head, .options, .trace]

    static let methods = acting + describing

    static func place(of item: OpenAPI.Item, at path: OpenAPI.Path) throws(OpenAPI.Error) -> OpenAPI.Path {
        guard let value = item.extensions["x-place"] else { return path }
        guard let place = value.string.flatMap({ OpenAPI.Path($0) }) else {
            throw .unexpected(value, at: JSON_Schema.Location(["paths", path.description, "x-place"]))
        }
        return place
    }
}
