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
        for root in schemas.document.components?.schemas?.names ?? [] where !done.contains(root) {
            var stack: [(name: String, targets: [String])] = [(root, try targets(root, &schemas))]
            while let top = stack.last {
                guard let target = top.targets.last else {
                    done.insert(top.name)
                    stack.removeLast()
                    continue
                }
                stack[stack.endIndex - 1].targets.removeLast()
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
        guard let schema = schemas.document.components?.schemas?[name] else { return [] }
        return try stored(try schemas.shape(schema), &schemas).map(\.name).reversed()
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
            let members = try schemas.alternatives(shape).members
            return members.count == 1 ? try stored(members[0], &schemas) : []
        }
        var targets: [(name: String, whole: Bool)] = []
        for (_, property) in shape.properties {
            targets += try stored(property, &schemas).map { (name: $0.name, whole: false) }
        }
        return targets
    }
}

extension Array {

    fileprivate var only: Element? { count == 1 ? self[0] : nil }
}
