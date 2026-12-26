import Product_Macro

extension OpenAPI.Media {

    @Memberwise
    public struct Encoding: Sendable, Hashable {

        public var type: String?

        public var headers: OpenAPI.Map<OpenAPI.Component<OpenAPI.Header>>?

        public var style: OpenAPI.Style?

        public var explode: Bool?

        public var reserved: Bool?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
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
