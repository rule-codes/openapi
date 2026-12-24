extension OpenAPI {

    public struct Item: Sendable, Hashable {

        public var reference: IETF.RFC.`3986`.URI?

        public var summary: String?

        public var description: String?

        public var operations: [OpenAPI.Method: OpenAPI.Operation]

        public var servers: [OpenAPI.Server]?

        public var parameters: [OpenAPI.Component<OpenAPI.Parameter>]?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            _ operations: [OpenAPI.Method: OpenAPI.Operation] = [:],
            reference: IETF.RFC.`3986`.URI? = nil,
            summary: String? = nil,
            description: String? = nil,
            servers: [OpenAPI.Server]? = nil,
            parameters: [OpenAPI.Component<OpenAPI.Parameter>]? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.operations = operations
            self.reference = reference
            self.summary = summary
            self.description = description
            self.servers = servers
            self.parameters = parameters
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Item: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        reference = try fields.take("$ref")
        summary = try fields.take("summary")
        description = try fields.take("description")
        operations = [:]
        for method in OpenAPI.Method.allCases { operations[method] = try fields.take(method.rawValue) }
        servers = try fields.take("servers")
        parameters = try fields.take("parameters")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("$ref", reference)
        fields.put("summary", summary)
        fields.put("description", description)
        for method in OpenAPI.Method.allCases { fields.put(method.rawValue, operations[method]) }
        fields.put("servers", servers)
        fields.put("parameters", parameters)
        fields.put(extensions)
        return fields.json
    }
}
