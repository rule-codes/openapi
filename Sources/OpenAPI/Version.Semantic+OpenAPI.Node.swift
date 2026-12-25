extension Version.Semantic: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        guard let version = Self(parsing: try String(value, at: location)) else { throw .unexpected(value, at: location) }
        self = version
    }

    var json: IETF.RFC.`8259`.Value { .string(description) }
}
