extension OpenAPI.Generator.Profile {

    public struct FormatType: Sendable, Hashable {

        public var type: String

        public var module: String

        public var json: String

        public var form: String

        public init(type: String, module: String, json: String, form: String) {
            self.type = type
            self.module = module
            self.json = json
            self.form = form
        }
    }
}

extension OpenAPI.Generator.Profile.FormatType {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var texts = try OpenAPI.Map(texts: value, at: location)
        let required = { (name: String) throws(OpenAPI.Error) -> String in
            guard let text = texts[name] else { throw .missing(name, at: location) }
            return text
        }
        self.init(type: try required("type"), module: try required("module"), json: try required("json"), form: try required("form"))
        for name in ["type", "module", "json", "form"] { texts[name] = nil }
        for (name, _) in texts { throw .unexpected(value, at: location.appending(name)) }
    }
}
