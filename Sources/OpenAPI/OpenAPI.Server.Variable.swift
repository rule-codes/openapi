extension OpenAPI.Server {

    public struct Variable: Sendable, Hashable {

        public var `enum`: [String]?

        public var `default`: String

        public var description: String?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            `default`: String,
            `enum`: [String]? = nil,
            description: String? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.enum = `enum`
            self.default = `default`
            self.description = description
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Server.Variable: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        `enum` = try fields.take("enum")
        `default` = try fields.require("default")
        description = try fields.take("description")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("enum", `enum`)
        fields.put("default", `default`)
        fields.put("description", description)
        fields.put(extensions)
        return fields.json
    }
}
