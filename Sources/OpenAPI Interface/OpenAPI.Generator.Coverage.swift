extension OpenAPI.Generator {

    public struct Coverage: Sendable, Hashable {

        public var missing: [String]

        public var foreign: [String]

        public var unread: [String]

        public var gaps: [Gap]

        public var headers: [String]

        public var replies: [String]
    }
}

extension OpenAPI.Generator.Coverage {

    public init(_ output: OpenAPI.Generator.Output, sources: some Swift::Sequence<String>) {
        typealias Stream = OpenAPI.Generator.Route.Stream
        var written: OpenAPI.Map<String> = [:]
        var unread: [String] = []
        var held: OpenAPI.Map<[String]> = [:]
        var answered: OpenAPI.Map<[String]> = [:]
        var records: [String: [String]] = [:]
        let sources = Swift.Array(sources)
        let marked = Set(output.marked.map { Route.pattern(ofOperation: $0.element) })
        for source in sources {
            records.merge(Route.records(in: source)) { $0 + $1 }
        }
        for source in sources where source.contains(Route.opening) {
            for route in Route.routes(in: source) {
                if route.isRead {
                    let pattern = route.pattern(marked: marked)
                    written[pattern] = route.description
                    held[pattern] = route.headers(declared: records)
                    answered[pattern] = route.replies(declared: records)
                } else {
                    unread.append(route.description)
                }
            }
        }
        var described: OpenAPI.Map<String> = [:]
        let streams = output.described.filter { output.streamed[$0] != nil }
        let wholes = output.described.filter { !output.alone.contains($0) }
        for (operation, isStream) in wholes.map({ ($0, false) }) + streams.map({ ($0, true) }) {
            let isBeside = isStream && !output.alone.contains(operation)
            let key = operation + (isBeside ? Stream.ending : "")
            if let addressed = output.addressed[key] {
                described[Route.pattern(ofOperation: addressed)] = key
                continue
            }
            var routed = operation
            if let base = output.bases[operation], let space = operation.firstIndex(of: " ") {
                let path = operation[operation.index(after: space)...]
                routed = "\(operation[..<space]) \(base)\(path == "/" ? "" : path)"
            }
            if let fixed = isStream ? output.streamed[operation] : output.fixed[operation], !fixed.isEmpty {
                routed += routed.contains("?") ? "&" + fixed.dropFirst() : fixed
            }
            if let marked = output.marked[key] {
                described[Route.pattern(ofOperation: marked) + " " + Route.pattern(of: String(routed.prefix { $0 != "#" }))] = key
                continue
            }
            described[Route.pattern(of: routed) + (isStream ? Stream.ending : "")] = key
        }
        missing = described.compactMap { pattern, operation in written[pattern] == nil ? operation : nil }
        if !output.asked.isEmpty {
            let text = sources.lazy.filter { $0.contains("GraphQL.Fields<") }.joined().filter { !$0.isWhitespace }
            missing += output.asked.compactMap { field, chosen in
                text.contains("(\(chosen.filter { !$0.isWhitespace }),named:") ? nil : field
            }
        }
        foreign = written.compactMap { pattern, route in described[pattern] == nil ? route : nil }
        self.unread = unread
        gaps = output.gaps
        let absent = { (declared: OpenAPI.Map<[String]>, held: OpenAPI.Map<[String]>) in
            described.flatMap { pattern, operation -> [String] in
                guard written[pattern] != nil else { return [] }
                let names = Set((held[pattern] ?? []).map { $0.lowercased() })
                return (declared[operation] ?? []).filter { !names.contains($0.lowercased()) }.map { "\(operation) \($0)" }
            }
        }
        headers = absent(output.headers, held)
        replies = absent(output.replied, answered)
    }

    public var isComplete: Bool { missing.isEmpty && gaps.isEmpty && headers.isEmpty && replies.isEmpty }
}

extension OpenAPI.Generator.Coverage: CustomStringConvertible {

    public var description: String {
        var lines = missing.map { "missing: \($0)" }
        lines += gaps.map(\.description)
        lines += headers.map { "header missing: \($0)" }
        lines += replies.map { "reply header missing: \($0)" }
        lines += foreign.map { "not in the description: \($0)" }
        lines += unread.map { "path not read: \($0)" }
        return lines.joined(separator: "\n")
    }
}
