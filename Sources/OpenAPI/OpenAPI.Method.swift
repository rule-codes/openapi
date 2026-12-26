extension OpenAPI {

    public enum Method: String, Sendable, Hashable, CaseIterable {
        case get
        case put
        case post
        case delete
        case options
        case head
        case patch
        case trace
        case query
    }
}
