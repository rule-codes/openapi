extension OpenAPI {

    public struct Components: Sendable, Hashable {

        public var schemas: OpenAPI.Map<JSON_Schema>?

        public var responses: OpenAPI.Map<OpenAPI.Component<OpenAPI.Response>>?

        public var parameters: OpenAPI.Map<OpenAPI.Component<OpenAPI.Parameter>>?

        public var examples: OpenAPI.Map<OpenAPI.Component<OpenAPI.Example>>?

        public var bodies: OpenAPI.Map<OpenAPI.Component<OpenAPI.Body>>?

        public var headers: OpenAPI.Map<OpenAPI.Component<OpenAPI.Header>>?

        public var schemes: OpenAPI.Map<OpenAPI.Component<OpenAPI.Security.Scheme>>?

        public var links: OpenAPI.Map<OpenAPI.Component<OpenAPI.Link>>?

        public var callbacks: OpenAPI.Map<OpenAPI.Component<OpenAPI.Callback>>?

        public var items: OpenAPI.Map<OpenAPI.Component<OpenAPI.Item>>?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            schemas: OpenAPI.Map<JSON_Schema>? = nil,
            responses: OpenAPI.Map<OpenAPI.Component<OpenAPI.Response>>? = nil,
            parameters: OpenAPI.Map<OpenAPI.Component<OpenAPI.Parameter>>? = nil,
            examples: OpenAPI.Map<OpenAPI.Component<OpenAPI.Example>>? = nil,
            bodies: OpenAPI.Map<OpenAPI.Component<OpenAPI.Body>>? = nil,
            headers: OpenAPI.Map<OpenAPI.Component<OpenAPI.Header>>? = nil,
            schemes: OpenAPI.Map<OpenAPI.Component<OpenAPI.Security.Scheme>>? = nil,
            links: OpenAPI.Map<OpenAPI.Component<OpenAPI.Link>>? = nil,
            callbacks: OpenAPI.Map<OpenAPI.Component<OpenAPI.Callback>>? = nil,
            items: OpenAPI.Map<OpenAPI.Component<OpenAPI.Item>>? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.schemas = schemas
            self.responses = responses
            self.parameters = parameters
            self.examples = examples
            self.bodies = bodies
            self.headers = headers
            self.schemes = schemes
            self.links = links
            self.callbacks = callbacks
            self.items = items
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Components: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        schemas = try fields.take("schemas")
        responses = try fields.take("responses")
        parameters = try fields.take("parameters")
        examples = try fields.take("examples")
        bodies = try fields.take("requestBodies")
        headers = try fields.take("headers")
        schemes = try fields.take("securitySchemes")
        links = try fields.take("links")
        callbacks = try fields.take("callbacks")
        items = try fields.take("pathItems")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("schemas", schemas)
        fields.put("responses", responses)
        fields.put("parameters", parameters)
        fields.put("examples", examples)
        fields.put("requestBodies", bodies)
        fields.put("headers", headers)
        fields.put("securitySchemes", schemes)
        fields.put("links", links)
        fields.put("callbacks", callbacks)
        fields.put("pathItems", items)
        fields.put(extensions)
        return fields.json
    }
}

extension OpenAPI.Components {

    public static func name(of target: IETF.RFC.`3986`.URI, in kind: PartialKeyPath<Self>) -> String? {
        guard let kind = kinds[kind] else { return nil }
        let prefix = "#/components/\(kind)/"
        guard target.value.hasPrefix(prefix) else { return nil }
        let token = target.value.dropFirst(prefix.count)
        guard !token.isEmpty, !token.contains("/") else { return nil }
        return String(token).replacing("~1", with: "/").replacing("~0", with: "~")
    }

    private static var kinds: [PartialKeyPath<Self>: String] {
        [
            \.schemas: "schemas",
            \.responses: "responses",
            \.parameters: "parameters",
            \.examples: "examples",
            \.bodies: "requestBodies",
            \.headers: "headers",
            \.schemes: "securitySchemes",
            \.links: "links",
            \.callbacks: "callbacks",
            \.items: "pathItems",
        ]
    }
}
