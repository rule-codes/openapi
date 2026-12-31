extension OpenAPI.Generator {

    struct Shape {

        var kinds: [JSON_Schema.Kind]?

        var properties: OpenAPI.Map<JSON_Schema> = [:]

        var required: [String] = []

        var origins: [String: [JSON_Schema]] = [:]

        var values: [IETF.RFC.`8259`.Value]?

        var any: [JSON_Schema]?

        var one: [JSON_Schema]?

        var others: [[JSON_Schema]] = []

        var varying: Set<String> = []

        var discriminator: IETF.RFC.`8259`.Value?

        var items: JSON_Schema?

        var minimumItems: Int?

        var additional: JSON_Schema?

        var format: String?

        var prefix: String?

        var encoding: String?

        var nullable = false

        var isSensitive = false

        var isNamed = false

        var deprecation: String?

        var deprecations: [String: String] = [:]

        var expands = false

        var formats: [OpenAPI.Generator.Format] = OpenAPI.Generator.Format.standard
    }
}

extension OpenAPI.Generator.Shape {

    init(_ schema: JSON_Schema) {
        guard case .object(let object) = schema else { return }
        nullable = schema.nullable
        for keyword in object.keywords {
            switch keyword {
            case .type(.one(let kind)): kinds = [kind]
            case .type(.any(let kinds)): self.kinds = kinds

            case .properties(let members):
                for member in members {
                    properties[member.name] = member.schema
                    origins[member.name] = [schema]
                }

            case .required(let names): required = names
            case .enum(let values): self.values = values
            case .const(let value): values = [value]
            case .format(let text): format = text
            case .contentEncoding(let text): encoding = text
            case .anyOf(let schemas): any = schemas
            case .oneOf(let schemas): one = schemas
            case .items(let schema): items = schema
            case .minItems(let count): minimumItems = Int("\(count)")
            case .additionalProperties(let schema): additional = schema
            case .other("x-expansionResources", _): expands = true
            case .other("x-sensitive", let value): isSensitive = value.bool == true
            case .other("x-named", let value): isNamed = value.bool == true

            case .other("x-deprecated", let value):
                deprecation = value.string
                for member in value.object ?? [:] { deprecations[member.key] = member.value.string }

            case .other("x-prefix", let value): prefix = value.string
            case .other("discriminator", let value): discriminator = value
            default: break
            }
        }
        separate(object)
    }

    private mutating func separate(_ object: JSON_Schema.Object) {
        let stated = (kinds ?? []).filter { $0 != .null }
        let separate = stated.contains(.number) ? stated.filter { $0 != .integer } : stated
        guard stated.count > 1, members.isEmpty, values == nil else { return }
        guard separate.count > 1 else {
            kinds = separate + (allowsNull ? [.null] : [])
            return
        }
        any = separate.map { kind in
            .object(JSON_Schema.Object([.type(.one(kind))] + object.keywords.filter { Self.limits($0, kind) }))
        }
        nullable = allowsNull
        (kinds, properties, required, origins) = (nil, [:], [], [:])
        (items, minimumItems, additional, format, encoding) = (nil, nil, nil, nil, nil)
    }

    static func choices(_ member: JSON_Schema) -> [JSON_Schema] {
        guard case .object(let object) = member else { return [member] }
        var listsKinds = false
        for keyword in object.keywords {
            switch keyword {
            case .type(.any): listsKinds = true
            case .ref, .allOf, .anyOf, .oneOf: return [member]
            default: break
            }
        }
        guard listsKinds, let choices = Self(member).any else { return [member] }
        return choices
    }

    private static func limits(_ keyword: JSON_Schema.Keyword, _ kind: JSON_Schema.Kind) -> Bool {
        switch keyword {
        case .other("x-sensitive", _): true
        case .properties, .required, .additionalProperties: kind == .object
        case .items, .minItems: kind == .array
        case .contentEncoding: kind == .string
        case .format(let name): ["decimal", "double", "float", "int32", "int64"].contains(name) ? kind != .string : kind == .string
        default: false
        }
    }

    var kind: JSON_Schema.Kind? {
        if let kinds { return kinds.first { $0 != .null } ?? .null }
        if !properties.isEmpty { return .object }
        return values?.allSatisfy { $0.string != nil } == true ? .string : nil
    }

    var stated: OpenAPI.Generator.Format? {
        guard kind == nil || kind == .string else { return nil }
        if let encoding { return ["base64", "base64url"].contains(encoding) ? stated(encoding) : nil }
        return format.flatMap(stated)
    }

    private func stated(_ name: String) -> OpenAPI.Generator.Format? {
        let name = OpenAPI.Generator.Format.canonical(name)
        return formats.first { $0.name == name }
    }

    var decimal: OpenAPI.Generator.Format? {
        kind == .number && format == "decimal" ? stated("decimal") : nil
    }

    var integer: String {
        switch format {
        case "uint64": "UInt64"
        case "uint": "UInt"
        case "uint32": "UInt32"
        case "int32": "Int32"
        default: "Int64"
        }
    }

    var members: [JSON_Schema] {
        if let any, !any.isEmpty { return any }
        return one ?? []
    }

    var groups: [[JSON_Schema]] { ([any ?? [], one ?? []] + others).filter { !$0.isEmpty } }

    var isEnumeration: Bool {
        let values = (values ?? []).compactMap(\.string).filter { !$0.isEmpty }
        return kind == .string && values.count > (isNamed ? 0 : 1) && Set(values.map { OpenAPI.Generator.Name($0).type }).count == values.count
    }

    var allowsNull: Bool { nullable || (kinds?.count ?? 0) > 1 && kinds?.contains(.null) == true }

    func without(_ property: String) -> Self {
        var shape = self
        shape.properties[property] = nil
        shape.required.removeAll { $0 == property }
        return shape
    }

    mutating func add(_ part: Self) {
        for (name, schema) in part.properties { properties[name] = properties[name].map { Self.restated($0, by: schema) } ?? schema }
        required += part.required
        isSensitive = isSensitive || part.isSensitive
        minimumItems = minimumItems ?? part.minimumItems
        varying.formUnion(part.varying)
        for (name, schemas) in part.origins { origins[name, default: []] += schemas }
        var groups = part.groups[...]
        if members.isEmpty, let first = groups.popFirst() { any = first }
        others += groups
        if let kinds = part.kinds, kinds != [.object] { self.kinds = kinds }
        values = values ?? part.values
        format = format ?? part.format
        encoding = encoding ?? part.encoding
        if additional == nil { additional = part.additional }
        if let part = part.items { items = items.map { Self.restated($0, by: part) } ?? part }
    }
}
