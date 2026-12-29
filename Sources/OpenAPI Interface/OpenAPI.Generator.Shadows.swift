extension OpenAPI.Generator {

    struct Shadows {

        private var paths: [String: [String]] = [:]
    }
}

extension OpenAPI.Generator.Shadows {

    typealias Route = OpenAPI.Generator.Route

    fileprivate enum Part {
        case word(String)
        case value(ending: String, isLong: Bool)
    }

    private struct Server: Equatable {
        let origin: String?
        let prefix: String?
    }

    private struct Read {
        let key: String
        let method: OpenAPI.Method
        let server: Server
        let parts: [Part]
        let marks: Set<String>
    }

    init(_ tree: OpenAPI.Generator.Tree, _ profile: OpenAPI.Generator.Profile) {
        var routes: [Route] = []
        var waiting = [tree]
        while let node = waiting.popLast() {
            routes += node.routes
            waiting += node.words.compactMap { node.children[$0] }
        }
        let reads = routes.filter { $0.argument == nil }.map { Self.read($0, profile) }
        for group in Dictionary(grouping: reads, by: \.method).values {
            for yielding in group where yielding.parts.contains(where: \.isValue) {
                let taken = group.lazy
                    .filter { $0.server == yielding.server && $0.marks.isSubset(of: yielding.marks) }
                    .compactMap { Self.path($0.parts, before: yielding.parts) }
                let unique = Set(taken)
                if !unique.isEmpty { paths[yielding.key] = unique.sorted() }
            }
        }
    }

    subscript(key: String) -> [String] { paths[key] ?? [] }

    private static func read(_ route: Route, _ profile: OpenAPI.Generator.Profile) -> Read {
        let reserved = Set(route.parameters.filter { $0.place == .path && $0.reserved == true }.map(\.name))
            .union(profile.reserved)
            .union(profile.addresses)
        var parts = route.base.segments.map { Part.word($0.description) }
        for segment in route.path.segments {
            guard case .parameter(let name)? = segment.parts.first else {
                parts.append(.word(segment.description))
                continue
            }
            let ending = segment.parts.dropFirst().map(\.description).joined()
            parts.append(.value(ending: ending, isLong: reserved.contains(name)))
        }
        let marks = route.address.parts(marking: route.marks) + route.fixed.map { "\($0.name)=\($0.value)" }
        return Read(key: route.key, method: route.method, server: Server(origin: route.origin, prefix: route.prefix), parts: parts, marks: Set(marks))
    }

    private static func path(_ taking: [Part], before yielding: [Part]) -> String? {
        var yielding = yielding
        var written: [String] = []
        for part in taking {
            if case .value(_, true) = part { return nil }
        }
        if let long = yielding.firstIndex(where: \.isLong), taking.count > yielding.count {
            let added = taking.dropFirst(yielding.count).map { _ in Part.value(ending: "", isLong: false) }
            yielding = yielding.prefix(long) + added + yielding.dropFirst(long)
        }
        guard taking.count == yielding.count else { return nil }
        var isFirst: Bool?
        for (one, other) in zip(taking, yielding) {
            switch (one, other) {
            case (.word(let word), .word(let same)):
                guard word == same else { return nil }
                written.append(word)

            case (.word(let word), .value(let ending, _)):
                guard word.hasSuffix(ending), !word.isEmpty else { return nil }
                isFirst = isFirst ?? true
                written.append(word)

            case (.value(let ending, _), .word(let word)):
                guard word.hasSuffix(ending), !word.isEmpty else { return nil }
                isFirst = isFirst ?? false
                written.append("{}" + ending)

            case (.value(let ending, _), .value(let other, _)):
                guard ending.hasSuffix(other) || other.hasSuffix(ending) else { return nil }
                written.append("{}" + ending)
            }
        }
        guard isFirst == true else { return nil }
        return written.joined(separator: "/")
    }
}

extension OpenAPI.Generator.Shadows.Part {

    fileprivate var isValue: Bool {
        guard case .value = self else { return false }
        return true
    }

    fileprivate var isLong: Bool {
        guard case .value(_, let isLong) = self else { return false }
        return isLong
    }
}
