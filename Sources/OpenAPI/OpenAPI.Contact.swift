extension OpenAPI {

    public struct Contact: Sendable, Hashable {

        public var name: String?

        public var url: IETF.RFC.`3986`.URI?

        public var email: IETF.RFC.`5321`.EmailAddress?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            name: String? = nil,
            url: IETF.RFC.`3986`.URI? = nil,
            email: IETF.RFC.`5321`.EmailAddress? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.name = name
            self.url = url
            self.email = email
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Contact: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        name = try fields.take("name")
        url = try fields.take("url")
        email = try fields.take("email")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("name", name)
        fields.put("url", url)
        fields.put("email", email)
        fields.put(extensions)
        return fields.json
    }
}
