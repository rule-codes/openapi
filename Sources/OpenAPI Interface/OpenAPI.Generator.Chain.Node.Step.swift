extension OpenAPI.Generator.Chain.Node {

    struct Step {

        let names: [String]

        let entry: String

        let given: String?

        var node: OpenAPI.Generator.Chain.Node
    }
}

extension OpenAPI.Generator.Chain.Node.Step {

    private static let general: Set<String> = ["id", "name", "key", "sha", "ref", "username", "login", "slug", "number"]

    private static let endings = ["_id", "_number", "_name", "_slug", "_sha", "_login", "_username"]

    var name: String? {
        if let given { return given }
        guard let last = names.last, !Self.general.contains(last) else { return nil }
        let ending = Self.endings.first(where: last.hasSuffix) ?? ""
        return OpenAPI.Generator.Name(String(last.dropLast(ending.count))).property
    }

    func parameters(after held: [OpenAPI.Generator.Call.Parameter]) -> [OpenAPI.Generator.Call.Parameter] {
        Array([node.first].compactMap(\.self).flatMap(\.parameters).dropFirst(held.count).prefix(names.count))
    }
}
