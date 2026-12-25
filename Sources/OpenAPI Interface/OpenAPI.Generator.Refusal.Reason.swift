extension OpenAPI.Generator.Refusal {

    public enum Reason: String, Sendable, Hashable {

        case unknown = "nothing the generator writes has this entry"

        case invalid = "the name is not a Swift name in the generator's form"

        case taken = "the name is already used at its place"
    }
}
