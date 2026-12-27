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
        while !rest.isEmpty {
            let literal = Self.taken(from: &rest)
            if !literal.isEmpty { parts.append(.literal(String(literal))) }
            guard let open = rest.popFirst() else { return }
            let name = Self.taken(from: &rest)
            guard open == "{", !name.isEmpty, rest.popFirst() == "}" else { return nil }
            parts.append(.parameter(String(name)))
        }
    }

    private static func taken(from rest: inout Substring) -> Substring {
        let text = rest.prefix { $0 != "{" && $0 != "}" }
        rest = rest.dropFirst(text.count)
        return text
    }

    public var description: String { parts.map(\.description).joined() }
}
