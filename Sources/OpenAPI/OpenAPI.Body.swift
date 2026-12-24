extension OpenAPI {

    public struct Body: Sendable, Hashable {

        public var description: String?

        public var content: OpenAPI.Map<OpenAPI.Media>

        public var required: Bool?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            content: OpenAPI.Map<OpenAPI.Media>,
            description: String? = nil,
            required: Bool? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.description = description
            self.content = content
            self.required = required
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Body: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        description = try fields.take("description")
        content = try fields.require("content")
        required = try fields.take("required")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("description", description)
        fields.put("content", content)
        fields.put("required", required)
        fields.put(extensions)
        return fields.json
    }
}
