extension Array: OpenAPI.Node where Element: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        guard case .array(let array) = value else { throw .unexpected(value, at: location) }
        self = []
        for (index, element) in array.enumerated() {
            append(try Element(element, at: location.appending(String(index))))
        }
    }

    var json: IETF.RFC.`8259`.Value { .array(IETF.RFC.`8259`.Array(map(\.json))) }
}
