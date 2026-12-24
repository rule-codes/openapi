extension OpenAPI.Media {

    public struct Encoding: Sendable, Hashable {

        public var type: String?

        public var headers: OpenAPI.Map<OpenAPI.Component<OpenAPI.Header>>?

        public var style: OpenAPI.Style?

        public var explode: Bool?

        public var reserved: Bool?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            type: String? = nil,
            headers: OpenAPI.Map<OpenAPI.Component<OpenAPI.Header>>? = nil,
            style: OpenAPI.Style? = nil,
            explode: Bool? = nil,
            reserved: Bool? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.type = type
            self.headers = headers
            self.style = style
            self.explode = explode
            self.reserved = reserved
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Media.Encoding: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        type = try fields.take("contentType")
        headers = try fields.take("headers")
        style = try fields.take("style")
        explode = try fields.take("explode")
        reserved = try fields.take("allowReserved")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("contentType", type)
        fields.put("headers", headers)
        fields.put("style", style)
        fields.put("explode", explode)
        fields.put("allowReserved", reserved)
        fields.put(extensions)
        return fields.json
    }
}
