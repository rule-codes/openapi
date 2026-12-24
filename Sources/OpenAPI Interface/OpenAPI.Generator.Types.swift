extension OpenAPI.Generator {

    struct Types {

        let space: String

        var schemas: Schemas

        private let names: [String: String]

        var loops: Loops

        private(set) var written: OpenAPI.Map<String> = [:]

        private var waiting: [String] = []

        private var open: [String] = []

        private var nested: [String] = []

        private(set) var owner: String?
    }
}

extension OpenAPI.Generator.Types {

    typealias Name = OpenAPI.Generator.Name
    typealias Encoding = OpenAPI.Generator.Encoding
    typealias Shape = OpenAPI.Generator.Shape

    init(document: OpenAPI.Document, profile: OpenAPI.Generator.Profile) {
        var names: [String: String] = [:]
        var used: Set<String> = Name.taken.union(Name.shared)
        for schema in document.components?.schemas?.names ?? [] {
            var name = Name(schema).type
            while used.contains(name) { name += "Value" }
            used.insert(name)
            names[schema] = name
        }
        self.init(
            space: profile.namespace,
            schemas: OpenAPI.Generator.Schemas(document),
            names: names,
            loops: OpenAPI.Generator.Loops()
        )
    }

    private init(space: String, schemas: OpenAPI.Generator.Schemas, names: [String: String], loops: OpenAPI.Generator.Loops) {
        self.space = space
        self.schemas = schemas
        self.names = names
        self.loops = loops
    }

    mutating func drain() -> String {
        defer { nested = [] }
        return nested.isEmpty ? "" : "\n" + nested.joined(separator: "\n")
    }

    mutating func hoist(_ texts: [String], into holder: String) {
        nested += texts.map { "extension \(holder) {\n\($0)}\n" }
    }

    mutating func named() throws(OpenAPI.Error) -> OpenAPI.Map<String> {
        var files: OpenAPI.Map<String> = [:]
        var next = 0
        while next < waiting.count {
            let schema = waiting[next]
            next += 1
            guard let name = names[schema], let definition = schemas.document.components?.schemas?[schema] else { continue }
            owner = schema
            defer { owner = nil }
            let shape = try schemas.shape(definition)
            let text: String
            if shape.properties.isEmpty {
                let members = try schemas.alternatives(shape).members
                text = try union(name, members, in: space, .json)
            } else {
                text = try record(name, shape, in: space, .json).text
            }
            files["Types.\(name)"] = "extension \(space) {\n\(text)}\n" + drain()
        }
        return files
    }
}

extension OpenAPI.Generator.Types {

    private static func fresh(_ name: String, in holder: String, _ used: inout Set<String>) -> String {
        var name = name
        let own = holder.split(separator: ".").last.map(String.init)
        while Name.taken.contains(name) || name == own || used.contains(name) { name += "Value" }
        used.insert(name)
        return name
    }

    mutating func type(
        _ schema: JSON_Schema,
        named property: String,
        in holder: String,
        _ encoding: Encoding,
        _ body: inout [String],
        _ used: inout Set<String>
    ) throws(OpenAPI.Error) -> String {
        let shape = try schemas.shape(schema)
        guard let target = OpenAPI.Generator.Schemas.reference(schema),
            let name = OpenAPI.Components.name(of: target, in: \.schemas),
            try isNamed(shape)
        else {
            return try type(shape, named: property, in: holder, encoding, &body, &used)
        }
        switch encoding {
        case .json:
            guard let type = names[name] else { throw .unresolved(target) }
            if written[name] == nil {
                written[name] = type
                waiting.append(name)
            }
            return "\(space).\(type)"

        case .form:
            guard !open.contains(name) else { return "Form.Text" }
            open.append(name)
            defer { open.removeLast() }
            return try type(shape, named: property, in: holder, encoding, &body, &used)
        }
    }

    private mutating func isNamed(_ shape: Shape) throws(OpenAPI.Error) -> Bool {
        if shape.properties.isEmpty { return try schemas.alternatives(shape).members.count > 1 }
        return shape.kind == .object
    }

    private mutating func type(
        _ shape: Shape,
        named property: String,
        in holder: String,
        _ encoding: Encoding,
        _ body: inout [String],
        _ used: inout Set<String>
    ) throws(OpenAPI.Error) -> String {
        let (members, clears) = try schemas.alternatives(shape)
        if !members.isEmpty, shape.properties.isEmpty {
            let type = try choice(shape, members, named: property, in: holder, encoding, &body, &used)
            return clears && encoding.isForm ? "\(space).Change<\(type)>" : type
        }
        switch shape.kind {
        case .object where !shape.properties.isEmpty:
            let name = Self.fresh(Name(property).type, in: holder, &used)
            body.append(try record(name, shape, in: holder, encoding).text)
            return "\(holder).\(name)"

        case .object:
            guard case .object(let object)? = shape.additional, !object.keywords.isEmpty else { return Self.open(encoding) }
            return "[String: \(try type(.object(object), named: property, in: holder, encoding, &body, &used))]"

        case .array:
            let items = shape.items ?? .object(JSON_Schema.Object())
            return "[\(try type(items, named: property, in: holder, encoding, &body, &used))]"

        case .string:
            return enumeration(shape, named: property, in: holder, encoding, &body, &used)

        case .integer: return "Int64"
        case .number: return "Double"
        case .boolean: return "Bool"
        case .null, nil: return Self.open(encoding)
        }
    }

    private static func open(_ encoding: Encoding) -> String { encoding.isForm ? "[String: String]" : "JSON" }

    private mutating func choice(
        _ shape: Shape,
        _ members: [JSON_Schema],
        named property: String,
        in holder: String,
        _ encoding: Encoding,
        _ body: inout [String],
        _ used: inout Set<String>
    ) throws(OpenAPI.Error) -> String {
        if members.count == 1 { return try type(members[0], named: property, in: holder, encoding, &body, &used) }
        if shape.expands, members.count == 2, try schemas.kind(members[0]) == .string {
            return "\(space).Expandable<\(try type(members[1], named: property, in: holder, encoding, &body, &used))>"
        }
        if encoding.isForm {
            var texts = true
            for member in members where try schemas.kind(member) != .string { texts = false }
            if texts { return "String" }
        }
        let name = Self.fresh(Name(property).type, in: holder, &used)
        body.append(try union(name, members, in: holder, encoding))
        return "\(holder).\(name)"
    }

    private func enumeration(
        _ shape: Shape,
        named property: String,
        in holder: String,
        _ encoding: Encoding,
        _ body: inout [String],
        _ used: inout Set<String>
    ) -> String {
        let texts = (shape.values ?? []).compactMap(\.string)
        let values = texts.filter { !$0.isEmpty }
        var cases: OpenAPI.Map<String> = [:]
        for value in values {
            let name = Name(value).property
            if cases[name] == nil { cases[name] = value }
        }
        guard cases.count == values.count, values.count > 1 else { return "String" }
        let name = Self.fresh(Name(property).type, in: holder, &used)
        body.append(Self.enumeration(name, cases, encoding))
        let type = "\(holder).\(name)"
        return texts.count > values.count && encoding.isForm ? "\(space).Change<\(type)>" : type
    }
}
