extension OpenAPI.Generator {

    struct Types {

        let profile: Profile

        let record: OpenAPI.Generator.Record

        var schemas: Schemas

        private var names: [String: String]

        private var suggested: [String: String] = [:]

        var cases: OpenAPI.Map<OpenAPI.Map<String>> = [:]

        private var told: Set<String> = []

        var keys: Set<String> = []

        private(set) var nestedNames: Set<String> = []

        private(set) var refusals: [OpenAPI.Generator.Refusal]

        var held: Set<Held> = []

        var loops: Loops

        var sizes = OpenAPI.Generator.Sizes()

        private(set) var written: OpenAPI.Map<String> = [:]

        private var reached: Set<String> = []

        private var inlined: Set<String> = []

        private var waiting: [(schema: String, type: String, encoding: Encoding)] = []

        private var encodings: [String: Encoding] = [:]

        var ordinary: Set<String> = []

        private var nested: [String] = []

        private(set) var owner: String?
    }
}

extension OpenAPI.Generator.Types {

    typealias Name = OpenAPI.Generator.Name
    typealias Encoding = OpenAPI.Generator.Encoding
    typealias Shape = OpenAPI.Generator.Shape

    init(
        document: OpenAPI.Document,
        profile: OpenAPI.Generator.Profile,
        record: OpenAPI.Generator.Record,
        suggested: [String: String] = [:]
    ) {
        var names: [String: String] = [:]
        var refusals: [OpenAPI.Generator.Refusal] = []
        let own = document.extensions["x-soap"] == nil ? [] : [Self.fault]
        var used: Set<String> = Name.Clash.types(of: profile.namespace).union(own)
        for (schema, name) in profile.types {
            if !Name.isType(name) {
                refusals.append(.init(kind: .type, entry: schema, reason: .invalid))
            } else if !used.insert(name).inserted {
                refusals.append(.init(kind: .type, entry: schema, reason: .taken))
            }
            names[schema] = name
        }
        let schemas = document.components?.schemas?.names ?? []
        let beginnings = profile.prefixes.map { $0 }.sorted { $0.name.count > $1.name.count }
        for (beginning, _) in beginnings where !schemas.contains(where: { $0.hasPrefix(beginning) }) {
            refusals.append(.init(kind: .prefix, entry: beginning, reason: .unknown))
        }
        var suggested = suggested
        for schema in schemas where suggested[schema] == nil {
            guard let (beginning, other) = beginnings.first(where: { schema.hasPrefix($0.name) }) else { continue }
            suggested[schema] = other + schema.dropFirst(beginning.count)
        }
        for schema in schemas where names[schema] == nil {
            guard let kept = record.types[schema], Name.isIdentifier(kept), used.insert(kept).inserted else { continue }
            names[schema] = kept
        }
        for (key, name) in profile.properties where !Name.isProperty(name) {
            refusals.append(.init(kind: .property, entry: key, reason: .invalid))
        }
        used.formUnion(record.types.filter { document.components?.schemas?[$0.name] == nil }.map(\.element))
        let reserved = Name.Clash.types(of: profile.namespace).union(own)
        let spelled = Set(schemas.map { Name(suggested[$0] ?? $0).type })
        for schema in schemas where names[schema] == nil {
            let type = Name(suggested[schema] ?? schema).type
            let name = used.contains(type) ? Name.Free(reserved: reserved, taken: used.union(spelled))(type) : type
            used.insert(name)
            names[schema] = name
        }
        self.init(
            profile: profile,
            record: record,
            schemas: OpenAPI.Generator.Schemas(document, formats: profile.known),
            names: names,
            refusals: refusals,
            loops: OpenAPI.Generator.Loops()
        )
        self.suggested = suggested
    }

    private init(
        profile: OpenAPI.Generator.Profile,
        record: OpenAPI.Generator.Record,
        schemas: OpenAPI.Generator.Schemas,
        names: [String: String],
        refusals: [OpenAPI.Generator.Refusal],
        loops: OpenAPI.Generator.Loops
    ) {
        self.profile = profile
        self.record = record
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

    mutating func conform(_ type: String, to name: String, _ text: String) {
        nested.append("extension \(type): \(name) {\n\(text)}\n")
    }

    mutating func named() throws(OpenAPI.Error) -> OpenAPI.Map<String> {
        var files: OpenAPI.Map<String> = [:]
        let encoding: Encoding = try schemas.isMarkupAlone() ? .xml : .json
        for schema in profile.records {
            guard let type = names[schema] else {
                refusals.append(.init(kind: .type, entry: schema, reason: .unknown))
                continue
            }
            _ = waited(schema, type, encoding)
        }
        while !waiting.isEmpty {
            let found = waiting
            waiting = []
            for (schema, name, encoding) in found {
                guard let definition = schemas.document.components?.schemas?[schema] else {
                    refusals.append(.init(kind: .type, entry: schema, reason: .unknown))
                    continue
                }
                owner = schema
                defer { owner = nil }
                let shape = try schemas.shape(definition)
                let text: String
                if shape.properties.isEmpty, shape.isNamed, let values = shape.values {
                    text = enumeration(name, values.compactMap(\.string).filter { !$0.isEmpty }, shape.deprecations, in: space, encoding)
                } else if shape.properties.isEmpty {
                    let members = try schemas.alternatives(shape).members
                    text = try union(name, members, in: space, encoding, told: shape.discriminator)
                } else {
                    text = try record(name, shape, in: space, encoding).text
                }
                files["Types.\(name)"] = "extension \(space) {\n\(text)}\n" + drain()
            }
        }
        for schema in profile.types.names where !reached.contains(schema) {
            refusals.append(.init(kind: .type, entry: schema, reason: .unknown))
        }
        for key in profile.properties.names where !keys.contains(key) {
            refusals.append(.init(kind: .property, entry: key, reason: .unknown))
        }
        for schema in profile.values.names where !told.contains(schema) {
            refusals.append(.init(kind: .value, entry: schema, reason: .unknown))
        }
        return files
    }

    mutating func claim(_ schema: String) -> String? {
        reached.insert(schema)
        written[schema] = names[schema]
        return names[schema]
    }

    static let fault = "Fault"

    mutating func faulted() -> (text: String, root: Root?)? {
        guard let soap = schemas.document.extensions["x-soap"]?.object else { return nil }
        var detail = Self.open(.xml)
        var root: Root?
        if let schema = soap["fault"]?.string, let type = names[schema] {
            detail = "\(space).\(waited(schema, type, .xml))"
            root = Root(operation: Self.fault, place: "detail", schema: OpenAPI.Generator.Schemas.named(schema))
        }
        return ("extension \(space) {\n    public typealias \(Self.fault) = W3C.SOAP.Fault<\(detail)>\n}\n", root)
    }

    mutating func declare(_ name: String, in holder: String) {
        if holder != space { nestedNames.insert("\(holder).\(name)") }
    }
}

extension OpenAPI.Generator.Types {

    static func fresh(_ name: String, in holder: String, _ encoding: Encoding, _ used: inout Set<String>) -> String {
        let name = Name.Free(reserved: Name.Clash.nested(in: holder, encoding), taken: used)(name)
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
        var encoding = encoding
        if encoding == .patch, try !schemas.clears(schema) { encoding = .json }
        guard let target = OpenAPI.Generator.Schemas.reference(schema) else {
            return try type(shape, named: property, in: holder, encoding, &body, &used)
        }
        guard let name = OpenAPI.Components.name(of: target, in: \.schemas), let known = names[name], try isNamed(shape) else {
            guard inlined.insert("\(target)").inserted else { return Self.open(encoding) }
            defer { inlined.remove("\(target)") }
            return try type(shape, named: property, in: holder, encoding, &body, &used)
        }
        if encoding.isForm, shape.properties.isEmpty, !shape.isNamed, try isText(try schemas.alternatives(shape).members) {
            return try type(shape, named: property, in: holder, encoding, &body, &used)
        }
        let reference = "\(space).\(waited(name, known, encoding))"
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
        let isPatch = encoding == .patch
        let isBeside = isPatch && ordinary.contains(schema)
        let isSecond = !encoding.isForm && !isPatch && encodings[schema].map { $0 != encoding } ?? false
        let suffix = encoding.isForm || isBeside || isSecond ? encoding.suffix : ""
        let key = encoding.isForm || isBeside ? "\(schema) (\(suffix))" : isSecond ? "\(schema) (\(encoding))" : schema
        if !encoding.isForm, !isPatch, !isSecond { encodings[schema] = encoding }
        if let type = written[key] { return type }
        let used = suffix.isEmpty ? [] : Set(names.values).union(written.map(\.element)).union(Name.Clash.types(of: space))
        var type = type + suffix
        if let kept = record.types[key], !suffix.isEmpty, Name.isIdentifier(kept), !used.contains(kept) { type = kept }
        type = Name.Free(taken: used)(type)
        written[key] = type
        waiting.append((schema, type, encoding))
        return type
    }

    mutating func isScalar(_ schema: JSON_Schema) throws(OpenAPI.Error) -> Bool {
        let shape = try schemas.shape(schema)
        let members = try schemas.alternatives(shape).members
        guard shape.properties.isEmpty, members.count > 1, try schemas.isPlain(members) else { return false }
        return try !isText(members)
    }

    mutating func scalar(_ schema: JSON_Schema, of variable: String) throws(OpenAPI.Error) -> String {
        var body: [String] = []
        var used: Set<String> = []
        if let target = OpenAPI.Generator.Schemas.reference(schema), OpenAPI.Components.name(of: target, in: \.schemas) != nil {
            return try type(schema, named: variable, in: space, .form(.repeated), &body, &used)
        }
        var key = "{\(variable)}"
        var count = 1
        while let other = schemas.document.components?.schemas?[key], other != schema {
            count += 1
            key = "{\(variable)} \(count)"
        }
        if names[key] == nil {
            schemas.add(schema, named: key)
            names[key] = Name(key).type
        }
        return "\(space).\(waited(key, Name(key).type, .form(.repeated)))"
    }

    private mutating func isNamed(_ shape: Shape) throws(OpenAPI.Error) -> Bool {
        if shape.properties.isEmpty {
            if shape.isNamed { return shape.isEnumeration }
            let members = try schemas.alternatives(shape).members
            if members.count > 1 { return true }
            return try schemas.tags(members) != nil
        }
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
            let name = Self.fresh(Name(property).type, in: holder, encoding, &used)
            body.append(try record(name, shape, in: holder, encoding).text)
            return "\(holder).\(name)"

        case .object:
            guard case .object(let object)? = shape.additional, !object.keywords.isEmpty else { return Self.open(encoding) }
            let value = try type(.object(object), named: property, in: holder, encoding, &body, &used)
            guard encoding.isJSON, value != Self.open(encoding), try schemas.nullable(.object(object)) else { return "[String: \(value)]" }
            return "[String: \(value)?]"

        case .array:
            let items = shape.items ?? .object(JSON_Schema.Object())
            let encoding = encoding == .patch ? .json : encoding
            let element = try type(items, named: property, in: holder, encoding, &body, &used)
            guard encoding == .json, element != Self.open(encoding), try schemas.nullable(items) else { return "[\(element)]" }
            return "[\(element)?]"

        case .string:
            let type = enumeration(shape, named: property, in: holder, encoding, &body, &used)
            return type == "String" ? shape.stated?.type ?? type : type

        case .integer: return shape.integer

        case .number:
            guard let decimal = shape.decimal else { return "Double" }
            return encoding.isJSON ? OpenAPI.Generator.Format.number.type : decimal.type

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
        let isTagged = try schemas.tags(members) != nil
        if members.count == 1, encoding.isForm || !isTagged { return try type(members[0], named: property, in: holder, encoding, &body, &used) }
        if shape.expands, members.count == 2, try schemas.kind(members[0]) == .string {
            return "\(space).Expandable<\(try type(members[1], named: property, in: holder, encoding, &body, &used))>"
        }
        if encoding.isForm, try isText(members) { return "String" }
        let name = Self.fresh(Name(property).type, in: holder, encoding, &used)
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
        guard shape.isEnumeration else { return "String" }
        let name = Self.fresh(Name(property).type, in: holder, encoding, &used)
        body.append(enumeration(name, values, shape.deprecations, in: holder, encoding))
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
        let schemas = encoding.isJSON ? try stated(schemas) : schemas
        var body: [String] = []
        var used: Set<String> = []
        var members: [Member] = []
        let tags = encoding.isForm ? nil : try self.schemas.tags(schemas)
        let clashes = Name.Clash.cases(encoding).union(["other"])
        let tagged = named((tags ?? [:]).map { Case(key: $0.name, name: Name($0.name).property) }, of: full, avoiding: clashes)
        used.formUnion(tagged.filter { $0.hasPrefix("_") })
        for ((tag, schema), name) in zip(tags ?? [:], tagged) {
            for member in schemas { held.insert(Held(owner: try self.schemas.resolved(member), key: tag)) }
            let type = try type(schema, named: tag, in: full, encoding, &body, &used)
            members.append(
                Member(name: name, type: type, test: "\(space).has(json, [\(Name.literal(tag))])", weight: (0, 0), schema: schema, tag: tag, isSensitive: try self.schemas.isSensitive(schema))
            )
        }
        let untagged = tags == nil ? schemas : []
        let choice = holder == space ? owner : nil
        let labels = zip(untagged, try labels(of: untagged, told: discriminator)).map { within(choice, named: name, $0) ?? $1 }
        let entries = zip(try keys(of: untagged), labels).map { Case(key: $0, name: $1) }
        let given = named(entries, of: full, avoiding: clashes)
        used.formUnion(given.filter { $0.hasPrefix("_") })
        for (schema, name) in zip(untagged, given) {
            let type = try type(schema, named: name, in: full, encoding, &body, &used)
            let (test, weight) = try test(schema, told: discriminator)
            members.append(Member(name: name, type: type, test: test, weight: weight, schema: schema, isSensitive: try self.schemas.isSensitive(schema)))
        }
        var text = "    public \(encoding.isForm ? "indirect " : "")enum \(name): \(encoding.conformances) {\n"
        for member in members {
            text += "        \(encoding.isForm ? "" : "indirect ")case \(Name.escaped(member.name))(\(member.type))\n"
        }
        let isPlain = encoding.isForm ? try self.schemas.isPlain(schemas) : false
        if !encoding.isForm || isPlain { text += "        case other(\(isPlain ? "String" : Self.open(encoding)))\n" }
        let coding = encoding == .xml ? try markup(members) : encoding.isForm ? forms(isPlain ? try ordered(members) : try narrowed(members), encoding, isPlain: isPlain) : alternatives(members)
        hoist([coding] + body, into: full)
        conceal(members, isOpen: !encoding.isForm || isPlain, in: full)
        return text + "    }\n"
    }

    private mutating func stated(_ schemas: [JSON_Schema]) throws(OpenAPI.Error) -> [JSON_Schema] {
        var stated: [JSON_Schema] = []
        for schema in schemas {
            guard try self.schemas.isRemainder(schema) else {
                stated.append(schema)
                continue
            }
            let shape = try self.schemas.shape(schema)
            for name in shape.properties.names { hold(name, of: shape) }
        }
        return stated
    }

    private func within(_ choice: String?, named type: String, _ member: JSON_Schema) -> String? {
        guard let choice, let key = OpenAPI.Generator.Schemas.component(member) else { return nil }
        let words = key.split(separator: ".", omittingEmptySubsequences: false)
        let beginning = words.dropLast().joined(separator: ".")
        guard words.count > 1, let last = words.last, choice.hasPrefix(beginning), choice.dropFirst(beginning.count).first?.isUppercase != false
        else { return nil }
        guard let given = profile.types[key] else { return Name(String(last)).property }
        return Name(given.hasPrefix(type) && given != type ? String(given.dropFirst(type.count)) : given).property
    }

    func component(_ schema: JSON_Schema) -> String? {
        OpenAPI.Generator.Schemas.component(schema).map { profile.types[$0] ?? suggested[$0] ?? $0 }
    }

    mutating func label(
        _ schema: JSON_Schema,
        isAmbiguous: Bool
    ) throws(OpenAPI.Error) -> String {
        let shape = try schemas.shape(schema)
        switch shape.kind {
        case .object:
            guard let name = component(schema) else { return try alone(schema) }
            let constants = try schemas.constants(schema)
            let label = Name(constants["object"]?.string ?? name).property
            return constants["deleted"]?.bool == true ? "deleted" + Name.capitalized(label) : label

        case .string:
            if isAmbiguous, shape.values == nil {
                if shape.stated?.isBytes == true { return "bytes" }
                if let format = shape.format { return Name(format).property }
            }
            guard let values = shape.values else { return "text" }
            return values.count == 1 ? Name(values[0].string ?? "").property : "choice"

        case .integer: return "integer"
        case .number: return "number"
        case .boolean: return "flag"

        case .array:
            guard isAmbiguous, let items = shape.items else { return "list" }
            let item = try label(items, isAmbiguous: true)
            return item + (item.hasSuffix("List") ? "s" : "List")

        case .null, nil:
            guard let name = component(schema) else { return "any" }
            return Name(name).property
        }
    }

    private mutating func test(
        _ schema: JSON_Schema,
        told discriminator: IETF.RFC.`8259`.Value?
    ) throws(OpenAPI.Error) -> (text: String, weight: (fixed: Int, required: Int)) {
        let shape = try schemas.shape(schema)
        switch shape.kind {
        case .object:
            var required: [String] = []
            for name in shape.required where !required.contains(name) {
                if let property = shape.properties[name], try schemas.nullable(property) { continue }
                required.append(name)
            }
            var constants: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
            for (name, _) in shape.properties { constants[name] = try schemas.fixed(name, of: shape) }
            var text = "json.isObject"
            var told = try told(schema, shape)
            if let (name, values) = Self.mapped(schema, by: discriminator), told[name] == nil { told[name] = values }
            for (name, values) in told {
                let isWhole = try shape.properties[name].map { property throws(OpenAPI.Error) in try schemas.shape(property).kind == .integer } ?? false
                let tests = values.map { value in
                    let literal = isWhole ? Int(value).map { ".number(\($0))" } : nil
                    return "json[\(Name.literal(name))] == \(literal ?? ".string(\(Name.literal(value)))")"
                }
                text += tests.count == 1 ? " && \(tests[0])" : " && (\(tests.joined(separator: " || ")))"
            }
            for (name, value) in constants where told[name] == nil {
                let literal = value.string.map { ".string(\(Name.literal($0)))" } ?? ".bool(\(value.bool == true))"
                text += " && json[\(Name.literal(name))] == \(literal)"
            }
            if constants.isEmpty, told.isEmpty, !required.isEmpty {
                text += " && \(space).has(json, [\(required.map(Name.literal).joined(separator: ", "))])"
            }
            return (text, ((constants.names + told.names).count, required.count))

        case .string:
            guard let values = shape.values, !values.isEmpty else { return ("json.isString", (0, 0)) }
            let literals = values.compactMap(\.string).map { ".string(\(Name.literal($0)))" }.joined(separator: ", ")
            return ("json.isString && [\(literals)].contains(json)", (0, 1))

        case .integer, .number: return ("json.isNumber", (0, 0))
        case .boolean: return ("json.isBool", (0, 0))
        case .array: return ("json.isArray", (0, 0))
        case .null, nil: return (try kinds(of: schema)?.joined(separator: " || ") ?? "true", (0, 0))
        }
    }

    private mutating func kinds(of schema: JSON_Schema, within: [JSON_Schema] = []) throws(OpenAPI.Error) -> [String]? {
        let shape = try schemas.shape(schema)
        guard !within.contains(schema) else { return [] }
        switch shape.kind {
        case .object: return ["json.isObject"]
        case .string: return ["json.isString"]
        case .integer, .number: return ["json.isNumber"]
        case .boolean: return ["json.isBool"]
        case .array: return ["json.isArray"]

        case .null, nil:
            var tests: [String] = []
            for member in try schemas.alternatives(shape).members {
                guard let found = try kinds(of: member, within: within + [schema]) else { return nil }
                tests += found.filter { !tests.contains($0) }
            }
            return tests.isEmpty ? nil : tests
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
        let ranked = Member.ranked(members)
        let last = ranked.enumerated().reduce(into: [String: Int]()) { last, entry in last[entry.element.test] = entry.offset }
        var text = "    public static var coder: \(space).Alternatives<Self> {\n        .init(\n"
        text += "            read: { (json: JSON) throws(JSON.Error) in\n"
        for (offset, member) in ranked.enumerated() {
            let coder = Encoding.json.coder(member.type)
            let read = "return .\(Name.escaped(member.name))(try \(coder).parse(json: \(member.tag.map { "json[\(Name.literal($0))]" } ?? "json")))"
            if last[member.test] != offset {
                text += "                if \(member.test) {\n"
                text += "                    do throws(JSON.Error) {\n                        \(read)\n                    } catch {}\n"
                text += "                }\n"
            } else {
                text += "                if \(member.test) { \(read) }\n"
            }
        }
        text += "                return .other(json)\n            },\n"
        text += "            write: { (value: Self) throws(JSON.Error) in\n"
        text += members.count > Self.most ? grouped(members) : whole(members)
        return text + "            }\n        )\n    }\n"
    }

    private static let most = 100

    private func whole(_ members: [Member]) -> String {
        var text = "                switch value {\n"
        for member in members { text += "                case .\(Name.escaped(member.name))(let value): \(written(member))\n" }
        return text + "                case .other(let value): value\n                }\n"
    }

    private func grouped(_ members: [Member]) -> String {
        var text = "                if case .other(let value) = value { return value }\n"
        let end = "                default: break\n                }\n"
        for (place, member) in members.enumerated() {
            if place.isMultiple(of: Self.most) { text += (place == 0 ? "" : end) + "                switch value {\n" }
            text += "                case .\(Name.escaped(member.name))(let value): return \(written(member))\n"
        }
        return text + end + "                throw .unknown\n"
    }

    private func written(_ member: Member) -> String {
        let coder = Encoding.json.coder(member.type)
        return member.tag.map { ".object([(\(Name.literal($0)), try \(coder).json(value))])" } ?? "try \(coder).json(value)"
    }

    private mutating func ordered(_ members: [Member]) throws(OpenAPI.Error) -> [Member] {
        var ranks: [Int: [Member]] = [:]
        for member in members {
            let shape = try schemas.shape(member.schema)
            let rank =
                switch shape.kind {
                case .integer: 0
                case .number: 1
                case .string where shape.stated == nil && shape.values == nil: 3
                default: shape.stated == nil ? 0 : 2
                }
            ranks[rank, default: []].append(member)
        }
        return (0...3).flatMap { ranks[$0] ?? [] }
    }

    private mutating func narrowed(_ members: [Member]) throws(OpenAPI.Error) -> [Member] {
        var free: [Member] = []
        var others: [Member] = []
        for member in members {
            let shape = try schemas.shape(member.schema)
            if shape.kind == .string, shape.values == nil, shape.stated == nil {
                free.append(member)
            } else {
                others.append(member)
            }
        }
        return others + free
    }

    private func forms(_ members: [Member], _ encoding: Encoding, isPlain: Bool) -> String {
        var text = "    public static var fields: \(space).Choices<Self> {\n        .init(\n"
        text += "            read: { (node: Form.Node) throws(Form.Error) in\n"
        for member in members {
            let coder = encoding.coder(member.type)
            text += "                if let value = \(space).read(\(coder), node) { return .\(Name.escaped(member.name))(value) }\n"
        }
        if isPlain { text += "                if case .value(let text) = node { return .other(text) }\n" }
        text += "                throw .shape(path: [], expected: \"one of \(members.count) forms\")\n            },\n"
        text += "            write: { (value: Self, node: inout Form.Node) throws(Form.Error) in\n                switch value {\n"
        for member in members {
            let coder = encoding.coder(member.type)
            text += "                case .\(Name.escaped(member.name))(let value): try \(coder).serialize(value, into: &node)\n"
        }
        if isPlain { text += "                case .other(let value): node = .value(value)\n" }
        return text + "                }\n            }\n        )\n    }\n"
    }
}
