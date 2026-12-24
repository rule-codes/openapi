extension OpenAPI.Security {

    public struct Flows: Sendable, Hashable {

        public var implicit: OpenAPI.Security.Flow?

        public var password: OpenAPI.Security.Flow?

        public var clientCredentials: OpenAPI.Security.Flow?

        public var authorizationCode: OpenAPI.Security.Flow?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            implicit: OpenAPI.Security.Flow? = nil,
            password: OpenAPI.Security.Flow? = nil,
            clientCredentials: OpenAPI.Security.Flow? = nil,
            authorizationCode: OpenAPI.Security.Flow? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.implicit = implicit
            self.password = password
            self.clientCredentials = clientCredentials
            self.authorizationCode = authorizationCode
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Security.Flows: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        implicit = try fields.take("implicit")
        password = try fields.take("password")
        clientCredentials = try fields.take("clientCredentials")
        authorizationCode = try fields.take("authorizationCode")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("implicit", implicit)
        fields.put("password", password)
        fields.put("clientCredentials", clientCredentials)
        fields.put("authorizationCode", authorizationCode)
        fields.put(extensions)
        return fields.json
    }
}
