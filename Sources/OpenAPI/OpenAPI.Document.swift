extension OpenAPI {

    public struct Document: Sendable, Hashable {

        public var version: Version.Semantic

        public var info: OpenAPI.Info

        public var dialect: IETF.RFC.`3986`.URI?

        public var servers: [OpenAPI.Server]?

        public var paths: OpenAPI.Paths?

        public var webhooks: OpenAPI.Map<OpenAPI.Component<OpenAPI.Item>>?

        public var components: OpenAPI.Components?

        public var security: [OpenAPI.Security.Requirement]?

        public var tags: [OpenAPI.Tag]?

        public var documentation: OpenAPI.Documentation?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            version: Version.Semantic,
            info: OpenAPI.Info,
            dialect: IETF.RFC.`3986`.URI? = nil,
            servers: [OpenAPI.Server]? = nil,
            paths: OpenAPI.Paths? = nil,
            webhooks: OpenAPI.Map<OpenAPI.Component<OpenAPI.Item>>? = nil,
            components: OpenAPI.Components? = nil,
            security: [OpenAPI.Security.Requirement]? = nil,
            tags: [OpenAPI.Tag]? = nil,
            documentation: OpenAPI.Documentation? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.version = version
            self.info = info
            self.dialect = dialect
            self.servers = servers
            self.paths = paths
            self.webhooks = webhooks
            self.components = components
            self.security = security
            self.tags = tags
            self.documentation = documentation
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Document {

    public init(_ value: IETF.RFC.`8259`.Value) throws(OpenAPI.Error) {
        let value = value["swagger"] == nil ? value : try OpenAPI.`2.0`(value).converted()
        var fields = try OpenAPI.Fields(value, at: JSON_Schema.Location())
        version = try fields.require("openapi")
        info = try fields.require("info")
        dialect = try fields.take("jsonSchemaDialect")
        servers = try fields.take("servers")
        paths = try fields.take("paths")
        webhooks = try fields.take("webhooks")
        components = try fields.take("components")
        security = try fields.take("security")
        tags = try fields.take("tags")
        documentation = try fields.take("externalDocs")
        extensions = fields.rest
    }

    public var value: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("openapi", version)
        fields.put("info", info)
        fields.put("jsonSchemaDialect", dialect)
        fields.put("servers", servers)
        fields.put("paths", paths)
        fields.put("webhooks", webhooks)
        fields.put("components", components)
        fields.put("security", security)
        fields.put("tags", tags)
        fields.put("externalDocs", documentation)
        fields.put(extensions)
        return fields.json
    }
}

extension OpenAPI.Document {

    public func resolve<Element>(
        _ component: OpenAPI.Component<Element>,
        in kind: KeyPath<OpenAPI.Components, OpenAPI.Map<OpenAPI.Component<Element>>?>
    ) throws(OpenAPI.Error) -> Element {
        var component = component
        var visited: Set<IETF.RFC.`3986`.URI> = []
        while true {
            switch component {
            case .inline(let element):
                return element

            case .reference(let reference):
                guard visited.insert(reference.target).inserted,
                    let name = OpenAPI.Components.name(of: reference.target, in: kind),
                    let next = components?[keyPath: kind]?[name]
                else {
                    throw .unresolved(reference.target)
                }
                component = next
            }
        }
    }

    public func schema(_ target: IETF.RFC.`3986`.URI) throws(OpenAPI.Error) -> JSON_Schema {
        guard let name = OpenAPI.Components.name(of: target, in: \.schemas), let schema = components?.schemas?[name] else {
            throw .unresolved(target)
        }
        return schema
    }
}
