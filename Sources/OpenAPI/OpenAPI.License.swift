extension OpenAPI {

    public struct License: Sendable, Hashable {

        public var name: String

        public var identifier: String?

        public var url: IETF.RFC.`3986`.URI?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            name: String,
            identifier: String? = nil,
            url: IETF.RFC.`3986`.URI? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.name = name
            self.identifier = identifier
            self.url = url
            self.extensions = extensions
        }
    }
}

extension OpenAPI.License: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        name = try fields.require("name")
        identifier = try fields.take("identifier")
        url = try fields.take("url")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("name", name)
        fields.put("identifier", identifier)
        fields.put("url", url)
        fields.put(extensions)
        return fields.json
    }
}
