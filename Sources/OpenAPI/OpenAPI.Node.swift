extension OpenAPI {

    protocol Node {

        init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error)

        var json: IETF.RFC.`8259`.Value { get }
    }
}

extension OpenAPI.Node where Self: RawRepresentable<String> {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        guard let text = value.string, let element = Self(rawValue: text) else { throw .unexpected(value, at: location) }
        self = element
    }

    var json: IETF.RFC.`8259`.Value { .string(rawValue) }
}
