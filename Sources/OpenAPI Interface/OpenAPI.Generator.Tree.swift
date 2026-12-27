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
            guard segments.starts(with: profile.root.segments) else { continue }
            if let words = profile.spelling.words(segments.dropFirst(profile.root.segments.count)) {
                places.append((path, address, words, item))
            } else {
                for method in Self.methods where item.operations[method] != nil {
                    gaps.append(OpenAPI.Generator.Gap(operation: Route.key(method, text), kind: .path))
                }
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
        for var route in routes {
            route.yield(beside: runs)
            insert(route, at: route.place[...])
        }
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
