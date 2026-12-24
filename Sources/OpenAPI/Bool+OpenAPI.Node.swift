extension Bool: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        guard let flag = value.bool else { throw .unexpected(value, at: location) }
        self = flag
    }

    var json: IETF.RFC.`8259`.Value { .bool(self) }
}
