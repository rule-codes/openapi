extension OpenAPI.Map<IETF.RFC.`8259`.Value> {

    init(members value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        guard let object = value.object else { throw .unexpected(value, at: location) }
        self.init()
        for member in object {
            guard self[member.key] == nil else { throw .unexpected(member.value, at: location.appending(member.key)) }
            self[member.key] = member.value
        }
    }
}

extension OpenAPI.Map<String> {

    init(texts value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        self.init()
        for (name, member) in try OpenAPI.Map(members: value, at: location) {
            self[name] = try member.text(at: location.appending(name))
        }
    }

    var json: IETF.RFC.`8259`.Value {
        .object(IETF.RFC.`8259`.Object(map { (key: $0.name, value: .string($0.element)) }))
    }
}

extension IETF.RFC.`8259`.Value {

    func text(at location: JSON_Schema.Location) throws(OpenAPI.Error) -> String {
        guard let string else { throw .unexpected(self, at: location) }
        return string
    }

    func texts(at location: JSON_Schema.Location) throws(OpenAPI.Error) -> [String] {
        guard let array else { throw .unexpected(self, at: location) }
        var texts: [String] = []
        for element in array { texts.append(try element.text(at: location)) }
        return texts
    }
}
