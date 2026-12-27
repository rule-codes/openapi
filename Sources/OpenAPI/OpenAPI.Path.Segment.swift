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
        var text = ""
        var isName = false
        for character in description {
            switch character {
            case "{":
                guard !isName else { return nil }
                if !text.isEmpty { parts.append(.literal(text)) }
                text = ""
                isName = true

            case "}":
                guard isName, !text.isEmpty else { return nil }
                parts.append(.parameter(text))
                text = ""
                isName = false

            default:
                text.append(character)
            }
        }
        guard !isName else { return nil }
        if !text.isEmpty { parts.append(.literal(text)) }
    }

    public var description: String { parts.map(\.description).joined() }
}
