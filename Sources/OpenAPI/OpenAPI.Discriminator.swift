extension OpenAPI {

    public struct Discriminator: Sendable, Hashable {

        public var property: String

        public var mapping: OpenAPI.Map<String>?

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            property: String,
            mapping: OpenAPI.Map<String>? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.property = property
            self.mapping = mapping
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Discriminator {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        property = try fields.require("propertyName")
        mapping = try fields.take("mapping")
        extensions = fields.rest
    }
}
