extension OpenAPI.Generator {

    struct Loops {

        private var closing: Set<Edge>?
    }
}

extension OpenAPI.Generator.Loops {

    private struct Edge: Hashable {
        let owner: String
        let target: String
    }
}

extension OpenAPI.Generator.Loops {

    mutating func closes(
        _ schema: JSON_Schema,
        in owner: String,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> Bool {
        if closing == nil { closing = try Self.closing(&schemas) }
        guard let target = try Self.stored(schema, &schemas).only, target.whole else { return false }
        return closing?.contains(Edge(owner: owner, target: target.name)) == true
    }

    private static func closing(_ schemas: inout OpenAPI.Generator.Schemas) throws(OpenAPI.Error) -> Set<Edge> {
        var closing: Set<Edge> = []
        var done: Set<String> = []
        for root in [schemas.document.components?.schemas].compactMap(\.self).flatMap(\.names) where !done.contains(root) {
            var stack: [(name: String, targets: [String])] = [(root, try targets(root, &schemas))]
            while var top = stack.popLast() {
                guard let target = top.targets.popLast() else {
                    done.insert(top.name)
                    continue
                }
                stack.append(top)
                if stack.contains(where: { $0.name == target }) {
                    closing.insert(Edge(owner: top.name, target: target))
                } else if !done.contains(target) {
                    stack.append((target, try targets(target, &schemas)))
                }
            }
        }
        return closing
    }

    private static func targets(
        _ name: String,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> [String] {
        var targets: [String] = []
        if let schema = schemas.document.components?.schemas?[name] {
            targets = try stored(try schemas.shape(schema), &schemas).map(\.name).reversed()
        }
        return targets
    }

    private static func stored(
        _ schema: JSON_Schema,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> [(name: String, whole: Bool)] {
        let shape = try schemas.shape(schema)
        if !shape.properties.isEmpty, let target = OpenAPI.Generator.Schemas.reference(schema),
            let name = OpenAPI.Components.name(of: target, in: \.schemas)
        {
            return [(name, true)]
        }
        return try stored(shape, &schemas)
    }

    private static func stored(
        _ shape: OpenAPI.Generator.Shape,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> [(name: String, whole: Bool)] {
        if shape.properties.isEmpty {
            return try schemas.alternatives(shape).members.only.map { member throws(OpenAPI.Error) in try stored(member, &schemas) } ?? []
        }
        var targets: [(name: String, whole: Bool)] = []
        for (_, property) in shape.properties {
            targets += try stored(property, &schemas).map { (name: $0.name, whole: false) }
        }
        return targets
    }
}

extension Array {

    fileprivate var only: Element? { count == 1 ? first : nil }
}
