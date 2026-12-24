extension OpenAPI.Security {

    public struct Flow: Sendable, Hashable {

        public var authorization: IETF.RFC.`3986`.URI?

        public var token: IETF.RFC.`3986`.URI?

        public var refresh: IETF.RFC.`3986`.URI?

        public var scopes: OpenAPI.Map<String>

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            scopes: OpenAPI.Map<String>,
            authorization: IETF.RFC.`3986`.URI? = nil,
            token: IETF.RFC.`3986`.URI? = nil,
            refresh: IETF.RFC.`3986`.URI? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.authorization = authorization
            self.token = token
            self.refresh = refresh
            self.scopes = scopes
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Security.Flow: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        authorization = try fields.take("authorizationUrl")
        token = try fields.take("tokenUrl")
        refresh = try fields.take("refreshUrl")
        scopes = try fields.require("scopes")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("authorizationUrl", authorization)
        fields.put("tokenUrl", token)
        fields.put("refreshUrl", refresh)
        fields.put("scopes", scopes)
        fields.put(extensions)
        return fields.json
    }
}
