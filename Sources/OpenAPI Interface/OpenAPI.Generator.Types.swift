extension OpenAPI.Generator {

    struct Types {

        let profile: Profile

        var schemas: Schemas

        private let names: [String: String]

        private var told: Set<String> = []

        private(set) var nestedNames: Set<String> = []

        private(set) var refusals: [OpenAPI.Generator.Refusal]

        var held: Set<Held> = []

        var loops: Loops

        private(set) var written: OpenAPI.Map<String> = [:]

        private var reached: Set<String> = []

        private var waiting: [(schema: String, type: String, encoding: Encoding)] = []

        private var encodings: [String: Encoding] = [:]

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
        var refusals: [OpenAPI.Generator.Refusal] = []
        var used: Set<String> = Name.taken.union(Name.shared)
        for (schema, name) in profile.types {
            if !Name.isType(name) {
                refusals.append(.init(kind: .type, entry: schema, reason: .invalid))
            } else if !used.insert(name).inserted {
                refusals.append(.init(kind: .type, entry: schema, reason: .taken))
            }
            names[schema] = name
        }
        for schema in document.components?.schemas?.names ?? [] where names[schema] == nil {
            var name = Name(schema).type
            while used.contains(name) { name += "Value" }
            used.insert(name)
            names[schema] = name
        }
        self.init(
            profile: profile,
            schemas: OpenAPI.Generator.Schemas(document, formats: profile.known),
            names: names,
            refusals: refusals,
            loops: OpenAPI.Generator.Loops()
        )
    }

    private init(
        profile: OpenAPI.Generator.Profile,
        schemas: OpenAPI.Generator.Schemas,
        names: [String: String],
        refusals: [OpenAPI.Generator.Refusal],
        loops: OpenAPI.Generator.Loops
    ) {
        self.profile = profile
        self.schemas = schemas
        self.names = names
        self.refusals = refusals
        self.loops = loops
    }

    var space: String { profile.namespace }

    mutating func drain() -> String {
        defer { nested = [] }
        return nested.isEmpty ? "" : "\n" + nested.joined(separator: "\n")
    }

    mutating func hoist(_ texts: [String], into holder: String) {
        nested += texts.map { "extension \(holder) {\n\($0)}\n" }
    }

    mutating func named() throws(OpenAPI.Error) -> OpenAPI.Map<String> {
        var files: OpenAPI.Map<String> = [:]
        for schema in profile.records {
            guard let type = names[schema] else {
                refusals.append(.init(kind: .type, entry: schema, reason: .unknown))
                continue
            }
            _ = waited(schema, type, .json)
        }
        var next = 0
        while next < waiting.count {
            let (schema, name, encoding) = waiting[next]
            next += 1
            guard let definition = schemas.document.components?.schemas?[schema] else { continue }
            owner = schema
            defer { owner = nil }
            let shape = try schemas.shape(definition)
            let text: String
            if shape.properties.isEmpty {
                let members = try schemas.alternatives(shape).members
                text = try union(name, members, in: space, encoding, told: shape.discriminator)
            } else {
                text = try record(name, shape, in: space, encoding).text
            }
            files["Types.\(name)"] = "extension \(space) {\n\(text)}\n" + drain()
        }
        for schema in profile.types.names where !reached.contains(schema) {
            refusals.append(.init(kind: .type, entry: schema, reason: .unknown))
        }
        for schema in profile.values.names where !told.contains(schema) {
            refusals.append(.init(kind: .value, entry: schema, reason: .unknown))
        }
        return files
    }

    mutating func declare(_ name: String, in holder: String) {
        if holder != space { nestedNames.insert("\(holder).\(name)") }
    }
}

extension OpenAPI.Generator.Types {

    static func fresh(_ name: String, in holder: String, _ used: inout Set<String>) -> String {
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
        if encoding.isForm, shape.properties.isEmpty, try isText(try schemas.alternatives(shape).members) {
            return try type(shape, named: property, in: holder, encoding, &body, &used)
        }
        guard let type = names[name] else { throw .unresolved(target) }
        let reference = "\(space).\(waited(name, type, encoding))"
        guard encoding.isForm, shape.properties.isEmpty, try schemas.alternatives(shape).clears else { return reference }
        return "\(space).Change<\(reference)>"
    }

    private mutating func isText(_ members: [JSON_Schema]) throws(OpenAPI.Error) -> Bool {
        for member in members {
            let shape = try schemas.shape(member)
            if shape.kind != .string || shape.stated != nil { return false }
        }
        return true
    }

    private mutating func waited(_ schema: String, _ type: String, _ encoding: Encoding) -> String {
        reached.insert(schema)
        let isSecond = !encoding.isForm && encodings[schema].map { $0 != encoding } ?? false
        let suffix = encoding.isForm ? encoding.suffix : isSecond ? (encoding == .xml ? "XML" : "JSON") : ""
        let key = encoding.isForm ? "\(schema) (\(suffix))" : isSecond ? "\(schema) (\(encoding))" : schema
        if !encoding.isForm, !isSecond { encodings[schema] = encoding }
        if let type = written[key] { return type }
        var type = type + suffix
        while !suffix.isEmpty, names.values.contains(type) || written.map(\.element).contains(type) { type += "Value" }
        written[key] = type
        waiting.append((schema, type, encoding))
        return type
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
            let element = try type(items, named: property, in: holder, encoding, &body, &used)
            guard encoding == .json, element != Self.open(encoding), try schemas.nullable(items) else { return "[\(element)]" }
            return "[\(element)?]"

        case .string:
            let type = enumeration(shape, named: property, in: holder, encoding, &body, &used)
            return type == "String" ? shape.stated?.type ?? type : type

        case .integer: return shape.integer
        case .number: return "Double"
        case .boolean: return "Bool"
        case .null, nil: return Self.open(encoding)
        }
    }

    private static func open(_ encoding: Encoding) -> String { encoding == .xml ? "XML" : encoding.isForm ? "[String: String]" : "JSON" }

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
        if encoding.isForm, try isText(members) { return "String" }
        let name = Self.fresh(Name(property).type, in: holder, &used)
        body.append(try union(name, members, in: holder, encoding, told: shape.discriminator))
        return "\(holder).\(name)"
    }

    private mutating func enumeration(
        _ shape: Shape,
        named property: String,
        in holder: String,
        _ encoding: Encoding,
        _ body: inout [String],
        _ used: inout Set<String>
    ) -> String {
        let texts = (shape.values ?? []).compactMap(\.string)
        let values = texts.filter { !$0.isEmpty }
        let cases = Name.caseNames(values)
        guard Set(values.map { Name($0).property }).count == values.count, values.count > 1 else { return "String" }
        let name = Self.fresh(Name(property).type, in: holder, &used)
        body.append(enumeration(name, cases, in: holder, encoding))
        let type = "\(holder).\(name)"
        return texts.count > values.count && encoding.isForm ? "\(space).Change<\(type)>" : type
    }
}

extension OpenAPI.Generator.Types {

    mutating func union(
        _ name: String,
        _ schemas: [JSON_Schema],
        in holder: String,
        _ encoding: Encoding,
        told discriminator: IETF.RFC.`8259`.Value? = nil
    ) throws(OpenAPI.Error) -> String {
        let full = "\(holder).\(name)"
        declare(name, in: holder)
        var body: [String] = []
        var used: Set<String> = []
        var members: [Member] = []
        let tags = encoding.isForm ? nil : try self.schemas.tags(schemas)
        for (tag, schema) in tags ?? [:] {
            var name = Name.caseName(tag)
            while name == "other" || members.contains(where: { $0.name == name }) { name += "Value" }
            for member in schemas { held.insert(Held(owner: try self.schemas.resolved(member), key: tag)) }
            let type = try type(schema, named: tag, in: full, encoding, &body, &used)
            members.append(Member(name: name, type: type, test: "\(space).has(json, [\(Name.literal(tag))])", weight: 0, schema: schema, tag: tag))
        }
        var kinds: [JSON_Schema.Kind?] = []
        for schema in tags == nil ? schemas : [] { kinds.append(try self.schemas.kind(schema)) }
        var held: Set<String> = []
        for schema in tags == nil ? schemas : [] {
            let kind = try self.schemas.kind(schema)
            var plain = try label(schema, isAmbiguous: false) { Name($0).property }
            while held.contains(plain) { plain += "Value" }
            held.insert(plain)
            var name = try label(schema, isAmbiguous: kinds.count { $0 == kind } > 1, spelling: Name.caseName)
            while name == "other" || members.contains(where: { $0.name == name }) { name += "Value" }
            let type = try type(schema, named: plain, in: full, encoding, &body, &used)
            let (test, weight) = try test(schema, told: discriminator)
            members.append(Member(name: name, type: type, test: test, weight: weight, schema: schema))
        }
        var text = "    public \(encoding.isForm ? "indirect " : "")enum \(name): \(encoding.conformances) {\n"
        for member in members {
            text += "        \(encoding.isForm ? "" : "indirect ")case \(Name.escaped(member.name))(\(member.type))\n"
        }
        if !encoding.isForm { text += "        case other(\(Self.open(encoding)))\n" }
        let coding = encoding == .xml ? try markup(members) : encoding.isForm ? forms(members, encoding) : alternatives(members)
        hoist([coding] + body, into: full)
        return text + "    }\n"
    }

    private mutating func label(
        _ schema: JSON_Schema,
        isAmbiguous: Bool,
        spelling: (String) -> String
    ) throws(OpenAPI.Error) -> String {
        let shape = try schemas.shape(schema)
        switch shape.kind {
        case .object:
            guard let target = OpenAPI.Generator.Schemas.reference(schema),
                let name = OpenAPI.Components.name(of: target, in: \.schemas)
            else { return "object" }
            let constants = try schemas.constants(schema)
            let label = spelling(constants["object"]?.string ?? name)
            return constants["deleted"]?.bool == true ? "deleted" + Name.capitalized(label) : label

        case .string:
            if isAmbiguous, shape.values == nil {
                if shape.stated?.isBytes == true { return "bytes" }
                if let format = shape.format { return spelling(format) }
            }
            guard let values = shape.values else { return "text" }
            return values.count == 1 ? spelling(values[0].string ?? "") : "choice"

        case .integer: return "integer"
        case .number: return "number"
        case .boolean: return "flag"

        case .array:
            guard isAmbiguous, let items = shape.items else { return "list" }
            return try label(items, isAmbiguous: true, spelling: spelling) + "List"

        case .null, nil:
            guard isAmbiguous, let target = OpenAPI.Generator.Schemas.reference(schema),
                let name = OpenAPI.Components.name(of: target, in: \.schemas)
            else { return "any" }
            return spelling(name)
        }
    }

    private mutating func test(
        _ schema: JSON_Schema,
        told discriminator: IETF.RFC.`8259`.Value?
    ) throws(OpenAPI.Error) -> (text: String, weight: Int) {
        let shape = try schemas.shape(schema)
        switch shape.kind {
        case .object:
            var required: [String] = []
            for name in shape.required {
                if let property = shape.properties[name], try schemas.nullable(property) { continue }
                required.append(name)
            }
            var constants: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
            for (name, _) in shape.properties { constants[name] = try schemas.fixed(name, of: shape) }
            var text = "json.isObject"
            var told = try told(schema, shape)
            if let (name, values) = Self.mapped(schema, by: discriminator), told[name] == nil { told[name] = values }
            for (name, values) in told {
                let tests = values.map { "json[\(Name.literal(name))] == .string(\(Name.literal($0)))" }
                text += tests.count == 1 ? " && \(tests[0])" : " && (\(tests.joined(separator: " || ")))"
            }
            for (name, value) in constants where told[name] == nil {
                let literal = value.string.map { ".string(\(Name.literal($0)))" } ?? ".bool(\(value.bool == true))"
                text += " && json[\(Name.literal(name))] == \(literal)"
            }
            if constants.isEmpty, told.isEmpty, !required.isEmpty {
                text += " && \(space).has(json, [\(required.map(Name.literal).joined(separator: ", "))])"
            }
            return (text, (constants.count + told.count) * 100 + required.count)

        case .string:
            guard let values = shape.values, !values.isEmpty else { return ("json.isString", 0) }
            let literals = values.compactMap(\.string).map { ".string(\(Name.literal($0)))" }.joined(separator: ", ")
            return ("json.isString && [\(literals)].contains(json)", 0)

        case .integer, .number: return ("json.isNumber", 0)
        case .boolean: return ("json.isBool", 0)
        case .array: return ("json.isArray", 0)
        case .null, nil: return ("true", 0)
        }
    }

    private static func mapped(
        _ schema: JSON_Schema,
        by discriminator: IETF.RFC.`8259`.Value?
    ) -> (String, [String])? {
        guard let discriminator = discriminator?.object, let property = discriminator["propertyName"]?.string,
            let mapping = discriminator["mapping"]?.object,
            let target = OpenAPI.Generator.Schemas.reference(schema),
            let name = OpenAPI.Components.name(of: target, in: \.schemas)
        else { return nil }
        let values = mapping.compactMap { member -> String? in
            let held = member.value.string
            return held == name || held?.hasSuffix("/schemas/\(name)") == true ? member.key : nil
        }
        return values.isEmpty ? nil : (property, values)
    }

    private mutating func told(_ schema: JSON_Schema, _ shape: Shape) throws(OpenAPI.Error) -> OpenAPI.Map<[String]> {
        guard let target = OpenAPI.Generator.Schemas.reference(schema),
            let name = OpenAPI.Components.name(of: target, in: \.schemas),
            let values = profile.values[name]
        else { return [:] }
        for (property, texts) in values where shape.properties[property] == nil || texts.isEmpty {
            let refusal = OpenAPI.Generator.Refusal(kind: .value, entry: "\(name).\(property)", reason: .unknown)
            if !refusals.contains(refusal) { refusals.append(refusal) }
        }
        told.insert(name)
        return values
    }

    private func alternatives(_ members: [Member]) -> String {
        let ordered = members.enumerated()
            .sorted { ($1.element.weight, $0.offset) < ($0.element.weight, $1.offset) }
            .map(\.element)
        var text = "    public static var coder: \(space).Alternatives<Self> {\n        .init(\n"
        text += "            read: { (json: JSON) throws(JSON.Error) in\n"
        for (index, member) in ordered.enumerated() {
            let coder = Encoding.json.coder(member.type)
            let read = "return .\(Name.escaped(member.name))(try \(coder).parse(json: \(member.tag.map { "json[\(Name.literal($0))]" } ?? "json")))"
            if ordered[(index + 1)...].contains(where: { $0.test == member.test }) {
                text += "                if \(member.test) {\n"
                text += "                    do throws(JSON.Error) {\n                        \(read)\n                    } catch {}\n"
                text += "                }\n"
            } else {
                text += "                if \(member.test) { \(read) }\n"
            }
        }
        text += "                return .other(json)\n            },\n"
        text += "            write: { (value: Self) throws(JSON.Error) in\n                switch value {\n"
        for member in members {
            let coder = Encoding.json.coder(member.type)
            text +=
                "                case .\(Name.escaped(member.name))(let value): \(member.tag.map { ".object([(\(Name.literal($0)), try \(coder).json(value))])" } ?? "try \(coder).json(value)")\n"
        }
        text += "                case .other(let value): value\n                }\n            }\n"
        return text + "        )\n    }\n"
    }

    private func forms(_ members: [Member], _ encoding: Encoding) -> String {
        var text = "    public static var fields: \(space).Choices<Self> {\n        .init(\n"
        text += "            read: { (node: Form.Node) throws(Form.Error) in\n"
        for member in members {
            let coder = encoding.coder(member.type)
            text += "                if let value = \(space).read(\(coder), node) { return .\(Name.escaped(member.name))(value) }\n"
        }
        text += "                throw .shape(path: [], expected: \"one of \(members.count) forms\")\n            },\n"
        text += "            write: { (value: Self, node: inout Form.Node) throws(Form.Error) in\n                switch value {\n"
        for member in members {
            let coder = encoding.coder(member.type)
            text += "                case .\(Name.escaped(member.name))(let value): try \(coder).serialize(value, into: &node)\n"
        }
        return text + "                }\n            }\n        )\n    }\n"
    }
}
