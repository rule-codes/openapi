extension OpenAPI {

    public struct Documentation: Sendable, Hashable {

        public var description: String?

        public var url: IETF.RFC.`3986`.URI

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            url: IETF.RFC.`3986`.URI,
            description: String? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.description = description
            self.url = url
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Documentation: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        description = try fields.take("description")
        url = try fields.require("url")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("description", description)
        fields.put("url", url)
        fields.put(extensions)
        return fields.json
    }
}
