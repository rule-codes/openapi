extension OpenAPI.Generator.Gap {

    public enum Kind: Sendable, Hashable {

        case path

        case outside

        case body(String)

        case reply(String)

        case header(String, media: String)

        case replied(String, media: String)

        case property(String)

        case stream(String)
    }
}
