extension String: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        guard let text = value.string else { throw .unexpected(value, at: location) }
        self = text
    }

    var json: IETF.RFC.`8259`.Value { .string(self) }
}
