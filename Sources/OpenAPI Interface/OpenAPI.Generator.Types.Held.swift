extension OpenAPI.Generator.Types {

    struct Held: Hashable {

        let owner: JSON_Schema

        let key: String
    }
}

extension OpenAPI.Generator.Types {

    mutating func hold(_ key: String, of shape: Shape) {
        for owner in shape.origins[key] ?? [] { held.insert(Held(owner: owner, key: key)) }
    }

    func unheld(below roots: [Root]) throws(OpenAPI.Error) -> [OpenAPI.Generator.Gap] {
        var gaps: [OpenAPI.Generator.Gap] = []
        var seen: Set<JSON_Schema> = []
        var waiting = roots
        while !waiting.isEmpty {
            let roots = waiting
            waiting = []
            for root in roots {
                let schema = try schemas.resolved(root.schema)
                guard seen.insert(schema).inserted, case .object(let object) = schema else { continue }
                for keyword in object.keywords {
                    switch keyword {
                    case .properties(let members):
                        for member in members {
                            if held.contains(Held(owner: schema, key: member.name)) {
                                waiting.append(root.below(member.schema, ".\(member.name)"))
                            } else {
                                gaps.append(.init(operation: root.operation, kind: .property("\(root.place).\(member.name)")))
                            }
                        }

                    case .allOf(let parts), .anyOf(let parts), .oneOf(let parts):
                        for part in parts { waiting.append(root.below(part, "")) }

                    case .items(let items): waiting.append(root.below(items, "[]"))
                    case .additionalProperties(let value): waiting.append(root.below(value, "{}"))
                    default: break
                    }
                }
            }
        }
        return gaps
    }
}
