extension OpenAPI.Generator {

    public struct Coverage: Sendable, Hashable {

        public var missing: [String]

        public var foreign: [String]

        public var unread: [String]

        public var gaps: [Gap]
    }
}

extension OpenAPI.Generator.Coverage {

    public init(_ output: OpenAPI.Generator.Output, sources: some Swift::Sequence<String>) {
        var written: OpenAPI.Map<String> = [:]
        var unread: [String] = []
        for source in sources where source.contains(Route.opening) {
            for route in Route.routes(in: source) {
                if route.isRead {
                    written[route.pattern] = route.description
                } else {
                    unread.append(route.description)
                }
            }
        }
        var described: OpenAPI.Map<String> = [:]
        for operation in output.record.operations.names + output.gaps.filter({ $0.kind == .path }).map(\.operation) {
            var routed = operation
            if let base = output.bases[operation], let space = operation.firstIndex(of: " ") {
                routed = "\(operation[..<space]) \(base)\(operation[operation.index(after: space)...])"
            }
            described[Route.pattern(of: routed)] = operation
        }
        missing = described.compactMap { pattern, operation in written[pattern] == nil ? operation : nil }
        foreign = written.compactMap { pattern, route in described[pattern] == nil ? route : nil }
        self.unread = unread
        gaps = output.gaps
    }

    public var isComplete: Bool { missing.isEmpty && gaps.isEmpty }
}

extension OpenAPI.Generator.Coverage: CustomStringConvertible {

    public var description: String {
        var lines = missing.map { "missing: \($0)" }
        lines += gaps.map(\.description)
        lines += foreign.map { "not in the description: \($0)" }
        lines += unread.map { "path not read: \($0)" }
        return lines.joined(separator: "\n")
    }
}
