extension OpenAPI {

    public struct Link: Sendable, Hashable {

        public var reference: String?

        public var identifier: String?

        public var parameters: OpenAPI.Map<IETF.RFC.`8259`.Value>?

        public var body: IETF.RFC.`8259`.Value?

        public var description: String?

        public var server: OpenAPI.Server?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            reference: String? = nil,
            identifier: String? = nil,
            parameters: OpenAPI.Map<IETF.RFC.`8259`.Value>? = nil,
            body: IETF.RFC.`8259`.Value? = nil,
            description: String? = nil,
            server: OpenAPI.Server? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.reference = reference
            self.identifier = identifier
            self.parameters = parameters
            self.body = body
            self.description = description
            self.server = server
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Link: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        reference = try fields.take("operationRef")
        identifier = try fields.take("operationId")
        parameters = try fields.take("parameters")
        body = try fields.take("requestBody")
        description = try fields.take("description")
        server = try fields.take("server")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("operationRef", reference)
        fields.put("operationId", identifier)
        fields.put("parameters", parameters)
        fields.put("requestBody", body)
        fields.put("description", description)
        fields.put("server", server)
        fields.put(extensions)
        return fields.json
    }
}
