extension OpenAPI {

    public struct Reference: Sendable, Hashable {

        public var target: IETF.RFC.`3986`.URI

        public var summary: String?

        public var description: String?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            _ target: IETF.RFC.`3986`.URI,
            summary: String? = nil,
            description: String? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.target = target
            self.summary = summary
            self.description = description
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Reference: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        target = try fields.require("$ref")
        summary = try fields.take("summary")
        description = try fields.take("description")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("$ref", target)
        fields.put("summary", summary)
        fields.put("description", description)
        fields.put(extensions)
        return fields.json
    }
}
