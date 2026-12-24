extension OpenAPI {

    public struct Response: Sendable, Hashable {

        public var description: String

        public var headers: OpenAPI.Map<OpenAPI.Component<OpenAPI.Header>>?

        public var content: OpenAPI.Map<OpenAPI.Media>?

        public var links: OpenAPI.Map<OpenAPI.Component<OpenAPI.Link>>?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            description: String,
            headers: OpenAPI.Map<OpenAPI.Component<OpenAPI.Header>>? = nil,
            content: OpenAPI.Map<OpenAPI.Media>? = nil,
            links: OpenAPI.Map<OpenAPI.Component<OpenAPI.Link>>? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.description = description
            self.headers = headers
            self.content = content
            self.links = links
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Response: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        description = try fields.require("description")
        headers = try fields.take("headers")
        content = try fields.take("content")
        links = try fields.take("links")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("description", description)
        fields.put("headers", headers)
        fields.put("content", content)
        fields.put("links", links)
        fields.put(extensions)
        return fields.json
    }
}
