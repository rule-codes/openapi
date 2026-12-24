extension OpenAPI {

    public struct Example: Sendable, Hashable {

        public var summary: String?

        public var description: String?

        public var content: IETF.RFC.`8259`.Value?

        public var external: String?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            summary: String? = nil,
            description: String? = nil,
            content: IETF.RFC.`8259`.Value? = nil,
            external: String? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.summary = summary
            self.description = description
            self.content = content
            self.external = external
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Example: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        summary = try fields.take("summary")
        description = try fields.take("description")
        content = try fields.take("value")
        external = try fields.take("externalValue")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("summary", summary)
        fields.put("description", description)
        fields.put("value", content)
        fields.put("externalValue", external)
        fields.put(extensions)
        return fields.json
    }
}
