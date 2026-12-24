extension OpenAPI {

    public struct Parameter: Sendable, Hashable {

        public var name: String

        public var place: OpenAPI.Parameter.Place

        public var description: String?

        public var required: Bool?

        public var deprecated: Bool?

        public var empty: Bool?

        public var style: OpenAPI.Style?

        public var explode: Bool?

        public var reserved: Bool?

        public var schema: JSON_Schema?

        public var example: IETF.RFC.`8259`.Value?

        public var examples: OpenAPI.Map<OpenAPI.Component<OpenAPI.Example>>?

        public var content: OpenAPI.Map<OpenAPI.Media>?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            name: String,
            place: OpenAPI.Parameter.Place,
            description: String? = nil,
            required: Bool? = nil,
            deprecated: Bool? = nil,
            empty: Bool? = nil,
            style: OpenAPI.Style? = nil,
            explode: Bool? = nil,
            reserved: Bool? = nil,
            schema: JSON_Schema? = nil,
            example: IETF.RFC.`8259`.Value? = nil,
            examples: OpenAPI.Map<OpenAPI.Component<OpenAPI.Example>>? = nil,
            content: OpenAPI.Map<OpenAPI.Media>? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.name = name
            self.place = place
            self.description = description
            self.required = required
            self.deprecated = deprecated
            self.empty = empty
            self.style = style
            self.explode = explode
            self.reserved = reserved
            self.schema = schema
            self.example = example
            self.examples = examples
            self.content = content
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Parameter: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        name = try fields.require("name")
        place = try fields.require("in")
        description = try fields.take("description")
        required = try fields.take("required")
        deprecated = try fields.take("deprecated")
        empty = try fields.take("allowEmptyValue")
        style = try fields.take("style")
        explode = try fields.take("explode")
        reserved = try fields.take("allowReserved")
        schema = try fields.take("schema")
        example = try fields.take("example")
        examples = try fields.take("examples")
        content = try fields.take("content")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("name", name)
        fields.put("in", place)
        fields.put("description", description)
        fields.put("required", required)
        fields.put("deprecated", deprecated)
        fields.put("allowEmptyValue", empty)
        fields.put("style", style)
        fields.put("explode", explode)
        fields.put("allowReserved", reserved)
        fields.put("schema", schema)
        fields.put("example", example)
        fields.put("examples", examples)
        fields.put("content", content)
        fields.put(extensions)
        return fields.json
    }
}
