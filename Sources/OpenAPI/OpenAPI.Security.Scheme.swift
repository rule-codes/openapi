extension OpenAPI.Security {

    public struct Scheme: Sendable, Hashable {

        public var kind: OpenAPI.Security.Kind

        public var description: String?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            _ kind: OpenAPI.Security.Kind,
            description: String? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.kind = kind
            self.description = description
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Security.Scheme: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        let type: String = try fields.require("type")
        kind =
            switch type {
            case "apiKey": .key(name: try fields.require("name"), place: try fields.require("in"))
            case "http": .http(scheme: try fields.require("scheme"), format: try fields.take("bearerFormat"))
            case "mutualTLS": .mutual
            case "oauth2": .oauth(try fields.require("flows"))
            case "openIdConnect": .openID(try fields.require("openIdConnectUrl"))
            default: throw .unexpected(.string(type), at: location.appending("type"))
            }
        description = try fields.take("description")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        switch kind {
        case .key(let name, let place):
            fields.put("type", "apiKey")
            fields.put("name", name)
            fields.put("in", place)

        case .http(let scheme, let format):
            fields.put("type", "http")
            fields.put("scheme", scheme)
            fields.put("bearerFormat", format)

        case .mutual:
            fields.put("type", "mutualTLS")

        case .oauth(let flows):
            fields.put("type", "oauth2")
            fields.put("flows", flows)

        case .openID(let address):
            fields.put("type", "openIdConnect")
            fields.put("openIdConnectUrl", address)
        }
        fields.put("description", description)
        fields.put(extensions)
        return fields.json
    }
}
