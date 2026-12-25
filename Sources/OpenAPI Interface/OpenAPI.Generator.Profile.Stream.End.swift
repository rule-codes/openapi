extension OpenAPI.Generator.Profile.Stream {

    public enum End: Sendable, Hashable {

        case word(String)

        case part(String, [IETF.RFC.`8259`.Value])
    }
}

extension OpenAPI.Generator.Profile.Stream.End {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        if let word = value.string {
            self = .word(word)
            return
        }
        guard let object = value.object, object.count == 1, let member = object.first(where: { _ in true }) else {
            throw .unexpected(value, at: location)
        }
        let values = member.value.array.map(Swift.Array.init) ?? [member.value]
        guard !values.isEmpty, values.allSatisfy({ $0.string != nil || $0.bool != nil }) else {
            throw .unexpected(member.value, at: location.appending(member.key))
        }
        self = .part(member.key, values)
    }

    var text: String {
        switch self {
        case .word(let word): ".word(\(OpenAPI.Generator.Name.literal(word)))"

        case .part(let property, let values):
            ".part(\(OpenAPI.Generator.Name.literal(property)), [\(values.map(OpenAPI.Generator.Name.constant).joined(separator: ", "))])"
        }
    }
}
