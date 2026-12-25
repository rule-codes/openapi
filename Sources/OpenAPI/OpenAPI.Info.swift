extension OpenAPI {

    public struct Info: Sendable, Hashable {

        public var title: String

        public var summary: String?

        public var description: String?

        public var terms: IETF.RFC.`3986`.URI?

        public var contact: OpenAPI.Contact?

        public var license: OpenAPI.License?

        public var version: Version.Opaque

        public var extensions: OpenAPI.Map<IETF.RFC.`8259`.Value>

        public init(
            title: String,
            version: Version.Opaque,
            summary: String? = nil,
            description: String? = nil,
            terms: IETF.RFC.`3986`.URI? = nil,
            contact: OpenAPI.Contact? = nil,
            license: OpenAPI.License? = nil,
            extensions: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        ) {
            self.title = title
            self.summary = summary
            self.description = description
            self.terms = terms
            self.contact = contact
            self.license = license
            self.version = version
            self.extensions = extensions
        }
    }
}

extension OpenAPI.Info: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var fields = try OpenAPI.Fields(value, at: location)
        title = try fields.require("title")
        summary = try fields.take("summary")
        description = try fields.take("description")
        terms = try fields.take("termsOfService")
        contact = try fields.take("contact")
        license = try fields.take("license")
        version = try fields.require("version")
        extensions = fields.rest
    }

    var json: IETF.RFC.`8259`.Value {
        var fields = OpenAPI.Fields()
        fields.put("title", title)
        fields.put("summary", summary)
        fields.put("description", description)
        fields.put("termsOfService", terms)
        fields.put("contact", contact)
        fields.put("license", license)
        fields.put("version", version)
        fields.put(extensions)
        return fields.json
    }
}
