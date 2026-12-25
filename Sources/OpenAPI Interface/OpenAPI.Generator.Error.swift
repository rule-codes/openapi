extension OpenAPI.Generator {

    public enum Error: Swift.Error, Hashable {

        case description(OpenAPI.Error)

        case profile([Refusal])
    }
}
