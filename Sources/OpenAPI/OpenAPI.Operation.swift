extension OpenAPI {

    public struct Operation: Sendable, Hashable {

        public var tags: [String]?

        public var summary: String?

        public var description: String?

        public var documentation: OpenAPI.Documentation?

        public var identifier: String?

        public var parameters: [OpenAPI.Component<OpenAPI.Parameter>]?

        public var body: OpenAPI.Component<OpenAPI.Body>?

        public var responses: OpenAPI.Responses?

        public var callbacks: OpenAPI.Map<OpenAPI.Component<OpenAPI.Callback>>?

        public var deprecated: Bool?

        public var security: [OpenAPI.Security.Requirement]?

        public var servers: [OpenAPI.Server]?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            tags: [String]? = nil,
            summary: String? = nil,
            description: String? = nil,
            documentation: OpenAPI.Documentation? = nil,
            identifier: String? = nil,
            parameters: [OpenAPI.Component<OpenAPI.Parameter>]? = nil,
            body: OpenAPI.Component<OpenAPI.Body>? = nil,
            responses: OpenAPI.Responses? = nil,
            callbacks: OpenAPI.Map<OpenAPI.Component<OpenAPI.Callback>>? = nil,
            deprecated: Bool? = nil,
            security: [OpenAPI.Security.Requirement]? = nil,
            servers: [OpenAPI.Server]? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.tags = tags
            self.summary = summary
            self.description = description
            self.documentation = documentation
            self.identifier = identifier
            self.parameters = parameters
            self.body = body
            self.responses = responses
            self.callbacks = callbacks
            self.deprecated = deprecated
            self.security = security
            self.servers = servers
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Operation: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        tags = try fields.take("tags")
        summary = try fields.take("summary")
        description = try fields.take("description")
        documentation = try fields.take("externalDocs")
        identifier = try fields.take("operationId")
        parameters = try fields.take("parameters")
        body = try fields.take("requestBody")
        responses = try fields.take("responses")
        callbacks = try fields.take("callbacks")
        deprecated = try fields.take("deprecated")
        security = try fields.take("security")
        servers = try fields.take("servers")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("tags", tags)
        fields.put("summary", summary)
        fields.put("description", description)
        fields.put("externalDocs", documentation)
        fields.put("operationId", identifier)
        fields.put("parameters", parameters)
        fields.put("requestBody", body)
        fields.put("responses", responses)
        fields.put("callbacks", callbacks)
        fields.put("deprecated", deprecated)
        fields.put("security", security)
        fields.put("servers", servers)
        fields.put(extensions)
        return fields.json
    }
}
