extension JSON_Schema {

    public var nullable: Bool {
        if case .bool(true) = keyword("nullable") { true } else { false }
    }

    public var discriminator: OpenAPI.Discriminator? {
        get throws(OpenAPI.Error) {
            guard let value = keyword("discriminator") else { return nil }
            return try OpenAPI.Discriminator(value, at: JSON_Schema.Location(["discriminator"]))
        }
    }

    private func keyword(_ name: String) -> IETF.RFC.`8259`.Value? {
        guard case .object(let object) = self else { return nil }
        for case .other(name, let value) in object.keywords { return value }
        return nil
    }
}
