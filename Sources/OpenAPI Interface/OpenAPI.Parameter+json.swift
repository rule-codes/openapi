extension OpenAPI.Parameter {

    var json: JSON_Schema? {
        guard schema == nil else { return nil }
        return content?.first { Self.isJSON($0.0) }.map { $0.1.schema ?? .object(JSON_Schema.Object()) }
    }

    var untyped: String? {
        guard schema == nil, json == nil else { return nil }
        return content?.names.first
    }

    private static func isJSON(_ type: String) -> Bool {
        let essence = OpenAPI.Generator.Raw.essence(type)
        return essence.hasSuffix("/json") || essence.hasSuffix("+json")
    }
}
