extension IETF.RFC.`8259`.Value: OpenAPI.Node {

    init(_ value: Self, at location: JSON_Schema.Location) {
        self = value
    }

    var json: Self { self }
}
