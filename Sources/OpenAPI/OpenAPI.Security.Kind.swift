extension OpenAPI.Security {

    public enum Kind: Sendable, Hashable {

        case key(name: String, place: OpenAPI.Security.Place)

        case http(scheme: String, format: String?)

        case mutual

        case oauth(OpenAPI.Security.Flows)

        case openID(IETF.RFC.`3986`.URI)
    }
}
