extension OpenAPI.Generator {

    struct Formats {

        let profile: Profile

        init(_ profile: Profile) {
            self.profile = profile
        }
    }
}

extension OpenAPI.Generator.Formats {

    func applied(to document: OpenAPI.Document) -> (document: OpenAPI.Document, refusals: [OpenAPI.Generator.Refusal]) {
        var document = document
        var refusals: [OpenAPI.Generator.Refusal] = []
        let known = Set(profile.known.map(\.name) + [OpenAPI.Generator.Format.plain])
        for (schema, properties) in profile.formats {
            for (property, format) in properties {
                let entry = "\(schema).\(property)"
                guard let definition = document.components?.schemas?[schema] else {
                    refusals.append(.init(kind: .format, entry: entry, reason: .absent))
                    continue
                }
                guard known.contains(OpenAPI.Generator.Format.canonical(format)) else {
                    refusals.append(.init(kind: .format, entry: entry, reason: .unfit))
                    continue
                }
                var fit: Bool?
                let changed = Self.setting(format, of: property, in: definition, &fit)
                switch fit {
                case true?: document.components?.schemas?[schema] = changed
                case false?: refusals.append(.init(kind: .format, entry: entry, reason: .unfit))
                case nil: refusals.append(.init(kind: .format, entry: entry, reason: .absent))
                }
            }
        }
        return (document, refusals)
    }

    private static func setting(_ format: String, of property: String, in schema: JSON_Schema, _ fit: inout Bool?) -> JSON_Schema {
        guard case .object(var object) = schema else { return schema }
        object.keywords = object.keywords.map { keyword in
            switch keyword {
            case .properties(var members):
                for index in members.indices where members[index].name == property {
                    var found = false
                    members[index].schema = stating(format, members[index].schema, &found)
                    fit = found
                }
                return .properties(members)

            case .allOf(let parts):
                return .allOf(parts.map { setting(format, of: property, in: $0, &fit) })

            default:
                return keyword
            }
        }
        return .object(object)
    }

    private static func stating(_ format: String, _ schema: JSON_Schema, _ found: inout Bool) -> JSON_Schema {
        guard case .object(var object) = schema else { return schema }
        var isText = false
        object.keywords = object.keywords.compactMap { keyword in
            switch keyword {
            case .type(let kinds):
                switch kinds {
                case .one(let kind): isText = isText || kind == .string
                case .any(let kinds): isText = isText || kinds.contains(.string)
                }
                return keyword

            case .items(let items):
                return .items(stating(format, items, &found))

            case .anyOf(let members):
                return .anyOf(members.map { stating(format, $0, &found) })

            case .oneOf(let members):
                return .oneOf(members.map { stating(format, $0, &found) })

            case .format, .contentEncoding:
                return nil

            default:
                return keyword
            }
        }
        guard isText else { return .object(object) }
        found = true
        if format != OpenAPI.Generator.Format.plain { object.keywords.append(.format(format)) }
        return .object(object)
    }
}
