extension OpenAPI.Generator.Gap {

    public enum Kind: Sendable, Hashable {

        case path

        case body(String)

        case reply(String)

        case property(String)

        case stream(String)
    }
}
