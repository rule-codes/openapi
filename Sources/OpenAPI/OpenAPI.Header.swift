import Product_Macro

extension OpenAPI {

    @Memberwise
    public struct Header: Sendable, Hashable {

        public var description: String?

        public var required: Bool?

        public var deprecated: Bool?

        public var style: OpenAPI.Style?

        public var explode: Bool?

        public var schema: JSON_Schema?

        public var example: IETF.RFC.`8259`.Value?

        public var examples: OpenAPI.Map<OpenAPI.Component<OpenAPI.Example>>?

        public var content: OpenAPI.Map<OpenAPI.Media>?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
    }
}

extension OpenAPI.Header: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        description = try fields.take("description")
        required = try fields.take("required")
        deprecated = try fields.take("deprecated")
        style = try fields.take("style")
        explode = try fields.take("explode")
        schema = try fields.take("schema")
        example = try fields.take("example")
        examples = try fields.take("examples")
        content = try fields.take("content")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("description", description)
        fields.put("required", required)
        fields.put("deprecated", deprecated)
        fields.put("style", style)
        fields.put("explode", explode)
        fields.put("schema", schema)
        fields.put("example", example)
        fields.put("examples", examples)
        fields.put("content", content)
        fields.put(extensions)
        return fields.json
    }
}
