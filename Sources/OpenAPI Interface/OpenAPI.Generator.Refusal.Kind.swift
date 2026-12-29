extension OpenAPI.Generator.Refusal {

    public enum Kind: String, Sendable, Hashable {

        case operation = "operations"

        case step = "steps"

        case type = "types"

        case prefix = "prefixes"

        case property = "properties"

        case value = "values"

        case header = "omitted"

        case format = "formats"

        case parameter = "reserved"

        case address = "addresses"

        case placeholder = "placeholders"

        case stream = "streams"

        case queries = "graphql"

        case scalar = "graphql scalars"
    }
}
