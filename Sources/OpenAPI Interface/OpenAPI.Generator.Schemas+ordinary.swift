import JSON_Schema

extension OpenAPI.Generator.Schemas {

    func ordinary(beside records: [String]) throws(OpenAPI.Error) -> Set<String> {
        var (plain, patches) = try written()
        guard !patches.isEmpty else { return [] }
        plain += records.map(Self.named)
        var ordinary: Set<String> = []
        var patched: Set<String> = []
        var waiting = plain.map { (schema: $0, isPatch: false) } + patches.map { (schema: $0, isPatch: true) }
        while let (schema, isPatch) = waiting.popLast() {
            if let name = Self.component(schema) {
                let isNew = isPatch ? patched.insert(name).inserted : ordinary.insert(name).inserted
                if isNew, let held = document.components?.schemas?[name] { waiting.append((held, isPatch)) }
                continue
            }
            let shape = OpenAPI.Generator.Shape(schema)
            let held = shape.properties.map(\.element) + shape.groups.joined() + (Self.parts(schema) ?? []) + [shape.additional].compactMap(\.self)
            waiting += held.map { ($0, isPatch) }
            if let items = shape.items { waiting.append((items, false)) }
        }
        return ordinary
    }

    private func written() throws(OpenAPI.Error) -> (plain: [JSON_Schema], patches: [JSON_Schema]) {
        var plain: [JSON_Schema] = []
        var patches: [JSON_Schema] = []
        for (_, item) in document.paths?.items ?? [:] {
            for method in OpenAPI.Method.allCases {
                guard let operation = item.operations[method] else { continue }
                for parameter in try OpenAPI.Generator.Route.parameters(operation, item, document) {
                    plain += [parameter.schema].compactMap(\.self) + (parameter.content ?? [:]).compactMap(\.element.schema)
                }
                if let body = operation.body {
                    for (type, media) in try document.resolve(body, in: \.bodies).content {
                        guard let schema = media.schema else { continue }
                        if Self.isPatch(type) { patches.append(schema) } else { plain.append(schema) }
                    }
                }
                for reply in (operation.responses?.statuses ?? [:]).map(\.element) + [operation.responses?.default].compactMap(\.self) {
                    plain += (try document.resolve(reply, in: \.responses).content ?? [:]).compactMap(\.element.schema)
                }
            }
        }
        return (plain, patches)
    }
}
