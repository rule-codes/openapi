extension OpenAPI.Generator.Profile.Stream {

    public struct Mark: Sendable, Hashable {

        public var property: String

        public var value: String?

        public init(_ property: String, value: String? = nil) {
            self.property = property
            self.value = value
        }
    }
}

extension OpenAPI.Generator.Profile.Stream.Mark {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        if let property = value.string {
            self.init(property)
            return
        }
        guard let object = value.object, object.count == 1, let member = object.first(where: { _ in true }) else {
            throw .unexpected(value, at: location)
        }
        self.init(member.key, value: try member.value.text(at: location.appending(member.key)))
    }
}
