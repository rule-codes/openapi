extension Version.Opaque: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        self.init(try String(value, at: location))
    }

    var json: IETF.RFC.`8259`.Value { .string(value) }
}
