extension OpenAPI {

    public struct Media: Sendable, Hashable {

        public var schema: JSON_Schema?

        public var example: IETF.RFC.`8259`.Value?

        public var examples: OpenAPI.Map<OpenAPI.Component<OpenAPI.Example>>?

        public var encoding: OpenAPI.Map<OpenAPI.Media.Encoding>?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            schema: JSON_Schema? = nil,
            example: IETF.RFC.`8259`.Value? = nil,
            examples: OpenAPI.Map<OpenAPI.Component<OpenAPI.Example>>? = nil,
            encoding: OpenAPI.Map<OpenAPI.Media.Encoding>? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.schema = schema
            self.example = example
            self.examples = examples
            self.encoding = encoding
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Media: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        schema = try fields.take("schema")
        example = try fields.take("example")
        examples = try fields.take("examples")
        encoding = try fields.take("encoding")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("schema", schema)
        fields.put("example", example)
        fields.put("examples", examples)
        fields.put("encoding", encoding)
        fields.put(extensions)
        return fields.json
    }
}
