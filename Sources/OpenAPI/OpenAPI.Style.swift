extension OpenAPI {

    public enum Style: String, Sendable, Hashable, CaseIterable {
        case matrix
        case label
        case form
        case simple
        case spaceDelimited
        case pipeDelimited
        case deepObject
    }
}

extension OpenAPI.Style: OpenAPI.Node {}
