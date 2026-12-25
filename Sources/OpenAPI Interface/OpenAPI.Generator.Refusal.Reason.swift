extension OpenAPI.Generator.Refusal {

    public enum Reason: String, Sendable, Hashable {

        case unknown = "nothing the generator writes has this entry"

        case invalid = "the name is not a Swift name in the generator's form"

        case taken = "the name is already used at its place"

        case absent = "the description has no such property of this schema"

        case unfit = "the format is not one the generator has a type for, nor text, or the property holds no text"

        case followed = "an address is the last segment of its path, and its operation takes no query"
    }
}
