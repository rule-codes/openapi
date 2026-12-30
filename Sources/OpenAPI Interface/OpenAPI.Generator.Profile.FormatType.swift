import Product_Macro

extension OpenAPI.Generator.Profile {

    @Memberwise
    public struct FormatType: Sendable, Hashable {

        public var type: String

        public var module: String

        public var json: String

        public var form: String

        public var isItself: Bool = false
    }
}

extension OpenAPI.Generator.Profile.FormatType {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var members = try OpenAPI.Map(members: value, at: location)
        var isItself = false
        if let member = members["itself"] {
            guard let stated = member.bool else { throw .unexpected(member, at: location.appending("itself")) }
            isItself = stated
            members["itself"] = nil
        }
        var texts = OpenAPI.Map<String>()
        for (name, member) in members {
            texts[name] = try member.text(at: location.appending(name))
        }
        let required = { (name: String) throws(OpenAPI.Error) -> String in
            guard let text = texts[name] else { throw .missing(name, at: location) }
            return text
        }
        self.init(type: try required("type"), module: try required("module"), json: try required("json"), form: try required("form"), isItself: isItself)
        for name in ["type", "module", "json", "form"] { texts[name] = nil }
        for (name, _) in texts { throw .unexpected(value, at: location.appending(name)) }
    }
}
