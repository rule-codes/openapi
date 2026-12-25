extension OpenAPI.Generator {

    public struct Refusal: Sendable, Hashable {

        public var kind: Kind

        public var entry: String

        public var reason: Reason
    }
}

extension OpenAPI.Generator.Refusal: CustomStringConvertible {

    public var description: String { "\(kind.rawValue) \(entry): \(reason.rawValue)" }
}
