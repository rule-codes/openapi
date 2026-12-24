extension OpenAPI {

    public struct Tag: Sendable, Hashable {

        public var name: String

        public var description: String?

        public var documentation: OpenAPI.Documentation?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            name: String,
            description: String? = nil,
            documentation: OpenAPI.Documentation? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.name = name
            self.description = description
            self.documentation = documentation
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Tag: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        name = try fields.require("name")
        description = try fields.take("description")
        documentation = try fields.take("externalDocs")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("name", name)
        fields.put("description", description)
        fields.put("externalDocs", documentation)
        fields.put(extensions)
        return fields.json
    }
}
