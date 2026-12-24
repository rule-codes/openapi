extension OpenAPI {

    public struct Server: Sendable, Hashable {

        public var template: String

        public var description: String?

        public var variables: OpenAPI.Map<OpenAPI.Server.Variable>?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            template: String,
            description: String? = nil,
            variables: OpenAPI.Map<OpenAPI.Server.Variable>? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.template = template
            self.description = description
            self.variables = variables
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Server: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        template = try fields.require("url")
        description = try fields.take("description")
        variables = try fields.take("variables")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("url", template)
        fields.put("description", description)
        fields.put("variables", variables)
        fields.put(extensions)
        return fields.json
    }
}
