extension OpenAPI.Security {

    public enum Place: String, Sendable, Hashable, CaseIterable {
        case query
        case header
        case cookie
    }
}

extension OpenAPI.Security.Place: OpenAPI.Node {}
