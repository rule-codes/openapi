extension OpenAPI.Parameter {

    public enum Place: String, Sendable, Hashable, CaseIterable {
        case query
        case header
        case path
        case cookie
    }
}

extension OpenAPI.Parameter.Place: OpenAPI.Node {}
