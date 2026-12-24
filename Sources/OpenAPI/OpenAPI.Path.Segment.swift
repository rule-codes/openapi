extension OpenAPI.Path {

    public struct Segment: Sendable, Hashable {

        public var parts: [Part]

        public init(_ parts: [Part]) {
            self.parts = parts
        }
    }
}

extension OpenAPI.Path.Segment: LosslessStringConvertible {

    public init?(_ description: String) {
        parts = []
        var rest = description[...]
        while let open = rest.firstIndex(where: { $0 == "{" || $0 == "}" }) {
            guard rest[open] == "{", let close = rest[open...].firstIndex(of: "}") else { return nil }
            let name = rest[rest.index(after: open)..<close]
            guard !name.isEmpty, !name.contains("{") else { return nil }
            if open > rest.startIndex { parts.append(.literal(String(rest[..<open]))) }
            parts.append(.parameter(String(name)))
            rest = rest[rest.index(after: close)...]
        }
        if !rest.isEmpty { parts.append(.literal(String(rest))) }
    }

    public var description: String { parts.map(\.description).joined() }
}
