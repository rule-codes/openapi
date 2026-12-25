extension OpenAPI.Generator {

    public struct Gap: Sendable, Hashable {

        public var operation: String

        public var kind: Kind
    }
}

extension OpenAPI.Generator.Gap: CustomStringConvertible {

    public var description: String {
        switch kind {
        case .path: "path without words: \(operation)"
        case .body(let media): "body without a model: \(operation) (\(media))"
        case .reply(let media): "reply without a model: \(operation) (\(media))"
        case .stream(let media): "stream without a type: \(operation) (\(media))"
        case .property(let path): "property without a type: \(operation) \(path)"
        }
    }
}
