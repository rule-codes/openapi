extension OpenAPI {

    public enum Error: Swift.Error, Hashable {

        case missing(String, at: JSON_Schema.Location)

        case unexpected(IETF.RFC.`8259`.Value, at: JSON_Schema.Location)

        case schema(JSON_Schema.Error, at: JSON_Schema.Location)

        case unresolved(IETF.RFC.`3986`.URI)
    }
}
