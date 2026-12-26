extension OpenAPI.Generator.Refusal {

    public enum Reason: String, Sendable, Hashable {

        case unknown = "nothing the generator writes has this entry"

        case addressed = "an operation whose address is an argument takes no path or query parameter, and no other argument of its name"

        case invalid = "the name is not a Swift name in the generator's form"

        case taken = "the name is already used at its place"

        case absent = "the description has no such property of this schema"

        case unfit = "the format is not one the generator has a type for, nor text, or the property holds no text"

        case followed = "an address is the last segment of its path, and its operation takes no query"

        case unstated = "the description offers no typed stream here, so the profile states its kind and its part"

        case unexampled = "the place is not in an example or a default"

        case missing = "the description has no text at this place"

        case shared = "a replaced text stands here too: name this place in placeholders, where it is an example or a default"

        case unwritten = "the file does not write the text of this place in one piece, so it cannot be replaced there"

        case depended = "the generated code depends on the text at this place"
    }
}
