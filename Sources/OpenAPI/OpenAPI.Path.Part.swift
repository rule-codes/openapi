extension OpenAPI.Path {

    public enum Part: Sendable, Hashable {

        case literal(String)

        case parameter(String)
    }
}

extension OpenAPI.Path.Part: CustomStringConvertible {

    public var description: String {
        switch self {
        case .literal(let text): text
        case .parameter(let name): "{\(name)}"
        }
    }
}
