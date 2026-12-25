extension OpenAPI.Generator {

    public struct Coverage: Sendable, Hashable {

        public var missing: [String]

        public var foreign: [String]

        public var unread: [String]

        public var gaps: [Gap]

        public var headers: [String]
    }
}

extension OpenAPI.Generator.Coverage {

    public init(_ output: OpenAPI.Generator.Output, sources: some Swift::Sequence<String>) {
        var written: OpenAPI.Map<String> = [:]
        var unread: [String] = []
        var held: OpenAPI.Map<[String]> = [:]
        var records: [String: [String]] = [:]
        let sources = Swift.Array(sources)
        for source in sources {
            records.merge(Route.records(in: source)) { $0 + $1 }
        }
        for source in sources where source.contains(Route.opening) {
            for route in Route.routes(in: source) {
                if route.isRead {
                    written[route.pattern] = route.description
                    held[route.pattern] = route.headers(declared: records)
                } else {
                    unread.append(route.description)
                }
            }
        }
        var described: OpenAPI.Map<String> = [:]
        for operation in output.described {
            var routed = operation
            if let base = output.bases[operation], let space = operation.firstIndex(of: " ") {
                routed = "\(operation[..<space]) \(base)\(operation[operation.index(after: space)...])"
            }
            if let fixed = output.fixed[operation] {
                routed += routed.contains("?") ? "&" + fixed.dropFirst() : fixed
            }
            described[Route.pattern(of: routed)] = operation
        }
        missing = described.compactMap { pattern, operation in written[pattern] == nil ? operation : nil }
        foreign = written.compactMap { pattern, route in described[pattern] == nil ? route : nil }
        self.unread = unread
        gaps = output.gaps
        headers = described.flatMap { pattern, operation -> [String] in
            guard written[pattern] != nil else { return [] }
            let names = Set((held[pattern] ?? []).map { $0.lowercased() })
            return (output.headers[operation] ?? []).filter { !names.contains($0.lowercased()) }.map { "\(operation) \($0)" }
        }
    }

    public var isComplete: Bool { missing.isEmpty && gaps.isEmpty && headers.isEmpty }
}

extension OpenAPI.Generator.Coverage: CustomStringConvertible {

    public var description: String {
        var lines = missing.map { "missing: \($0)" }
        lines += gaps.map(\.description)
        lines += headers.map { "header missing: \($0)" }
        lines += foreign.map { "not in the description: \($0)" }
        lines += unread.map { "path not read: \($0)" }
        return lines.joined(separator: "\n")
    }
}
