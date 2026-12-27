extension OpenAPI.`2.0` {

    struct Object {

        private(set) var members: IETF.RFC.`8259`.Object

        private var location: JSON_Schema.Location
    }
}

extension OpenAPI.`2.0`.Object {

    init() {
        self.init(members: IETF.RFC.`8259`.Object(), location: JSON_Schema.Location())
    }

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        guard case .object(let members) = value else { throw .unexpected(value, at: location) }
        self.init(members: members, location: location)
    }

    subscript(_ name: String) -> IETF.RFC.`8259`.Value? {
        get { members[name] }
        set { members[name] = newValue }
    }

    var key: [IETF.RFC.`8259`.Value?] { [members["in"], members["name"]] }

    var isBody: Bool { members["in"] == "body" || members["in"] == "formData" }

    mutating func take(_ name: String) -> IETF.RFC.`8259`.Value? {
        let value = members[name]
        members[name] = nil
        return value
    }

    mutating func require(_ name: String) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        guard let value = take(name) else { throw .missing(name, at: location) }
        return value
    }

    mutating func list(_ name: String) throws(OpenAPI.Error) -> [IETF.RFC.`8259`.Value] {
        guard let value = take(name) else { return [] }
        guard case .array(let elements) = value else { throw .unexpected(value, at: location.appending(name)) }
        return Swift::Array(elements)
    }

    mutating func texts(_ name: String) throws(OpenAPI.Error) -> [String] {
        guard let value = take(name) else { return [] }
        return try Swift::Array(value, at: location.appending(name))
    }

    mutating func object(_ name: String) throws(OpenAPI.Error) -> Self {
        guard let value = take(name) else { return Self() }
        return try Self(value, at: location.appending(name))
    }

    mutating func put(_ name: String, _ object: Self) {
        if !object.members.isEmpty { members[name] = .object(object.members) }
    }
}
