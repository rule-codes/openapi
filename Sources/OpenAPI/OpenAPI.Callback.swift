extension OpenAPI {

    public struct Callback: Sendable, Hashable {

        public var items: OpenAPI.Map<OpenAPI.Item>

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(_ items: OpenAPI.Map<OpenAPI.Item>, extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]) {
            self.items = items
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Callback: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        items = [:]
        extensions = [:]
        for (name, element) in try OpenAPI.Map<IETF.RFC.`8259`.Value>(value, at: location) {
            if name.hasPrefix("x-") {
                extensions[name] = element
            } else {
                items[name] = try OpenAPI.Item(element, at: location.appending(name))
            }
        }
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put(items)
        fields.put(extensions)
        return fields.json
    }
}
