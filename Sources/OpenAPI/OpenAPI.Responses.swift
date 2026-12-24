extension OpenAPI {

    public struct Responses: Sendable, Hashable {

        public var `default`: OpenAPI.Component<OpenAPI.Response>?

        public var statuses: OpenAPI.Map<OpenAPI.Component<OpenAPI.Response>>

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            _ statuses: OpenAPI.Map<OpenAPI.Component<OpenAPI.Response>>,
            default: OpenAPI.Component<OpenAPI.Response>? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.statuses = statuses
            self.default = `default`
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Responses: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        `default` = try fields.take("default")
        statuses = [:]
        extensions = [:]
        for (name, element) in fields.rest {
            if name.hasPrefix("x-") {
                extensions[name] = element
            } else {
                statuses[name] = try OpenAPI.Component(element, at: location.appending(name))
            }
        }
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put(statuses)
        fields.put("default", `default`)
        fields.put(extensions)
        return fields.json
    }
}
