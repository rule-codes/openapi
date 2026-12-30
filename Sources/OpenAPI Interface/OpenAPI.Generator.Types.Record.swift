extension OpenAPI.Generator.Types {

    struct Record {
        let text: String
        let parameters: [Parameter]
        var fields: [Field] = []
    }
}

extension OpenAPI.Generator.Types {

    mutating func record(
        _ name: String,
        _ shape: Shape,
        in holder: String,
        _ encoding: Encoding,
        joined: Set<String> = [],
        json: [String: String] = [:]
    ) throws(OpenAPI.Error) -> Record {
        let full = "\(holder).\(name)"
        declare(name, in: holder)
        var body: [String] = []
        let all = try fields(shape, in: full, encoding, joined, json, &body)
        let defaulted = { (field: OpenAPI.Generator.Types.Field) in field.isRest || field.prefix != nil }
        let isSpared = { (field: OpenAPI.Generator.Types.Field) in field.optional || field.isKept }
        let fields = all.filter { !isSpared($0) && !defaulted($0) } + all.filter(isSpared) + all.filter(defaulted)
        let absent = all.filter { $0.optional && !defaulted($0) }
        let writesNull = encoding == .json && !absent.isEmpty && absent.allSatisfy { shape.required.contains($0.key) }
        var text = (writesNull ? "@Coded(keys: .snake)" : encoding.attribute).map { "    \($0)\n" } ?? ""
        text += "    public struct \(name): \(encoding.conformances) {\n"
        for field in fields {
            if encoding.isWritten {
            } else if field.isRest {
                text += encoding.isForm ? "        @Remaining\n" : "        @Rest\n"
            } else if let prefix = field.prefix {
                text += "        @Prefixed(\(Name.literal(prefix)))\n"
            } else if Name.snake(field.name) != field.key {
                text += "        @Named(\(Name.literal(field.key)))\n"
            }
            if !encoding.isWritten, let constant = field.constant, !shape.required.contains(field.key) {
                text += "        @Absent(\(field.type).\(constant))\n"
            }
            if encoding.isWritten, let reason = field.deprecation { text += "        \(Self.mark(reason))\n" }
            let binding = field.constant == nil ? "var" : "let"
            text += "        public \(binding) \(Name.escaped(field.name)): \(field.type)\(field.optional ? "?" : "")\n"
        }
        let parameters = fields.filter { $0.constant == nil }.map { field in
            Parameter(
                label: Name.escaped(field.name),
                type: field.type + (field.optional && !defaulted(field) ? "?" : ""),
                initial: defaulted(field) ? " = [:]" : field.optional ? " = nil" : field.isKept ? " = .kept" : "",
                isSensitive: field.isSensitive
            )
        }
        text += try initializer(parameters, of: shape, isDeprecated: encoding.isWritten && fields.contains { $0.deprecation != nil })
        for field in fields {
            if let constant = field.constant { text += "            self.\(Name.escaped(field.name)) = .\(constant)\n" }
        }
        text += "        }\n"
        if fields.contains(where: { $0.constant != nil }) { text += Self.reading(fields, encoding) }
        text += "    }\n"
        hoist((encoding.isWritten ? [try coding(fields, of: shape, encoding)] : []) + body, into: full)
        conceal(parameters, in: full)
        return Record(text: text, parameters: parameters, fields: fields)
    }

    static let silence = "@diagnose(DeprecatedDeclaration, as: ignored)"

    private static func mark(_ reason: String) -> String { "@available(*, deprecated, message: \(Name.literal(reason)))" }

    private mutating func initializer(_ parameters: [Parameter], of shape: Shape, isDeprecated: Bool = false) throws(OpenAPI.Error) -> String {
        var text = try sizes.isLarge(shape, in: owner, &loops, &schemas) ? "\n        @inline(never)\n" : "\n"
        if isDeprecated { text += "        \(Self.silence)\n" }
        text += "        public init(" + parameters.map(\.declaration).joined(separator: ", ") + ") {\n"
        for parameter in parameters { text += "            \(parameter.assignment)\n" }
        return text
    }

    private mutating func fields(
        _ shape: Shape,
        in full: String,
        _ encoding: Encoding,
        _ joined: Set<String>,
        _ json: [String: String],
        _ body: inout [String]
    ) throws(OpenAPI.Error) -> [Field] {
        var fields: [Field] = []
        var labels: Set<String> = []
        var used: Set<String> = []
        let taken = Set(shape.properties.names.map(spelled))
        for (key, schema) in shape.properties {
            hold(key, of: shape)
            let isSensitive = try schemas.isSensitive(schema)
            let property = spelled(key)
            keys.insert(key)
            let isSpelledElsewhere = property != key && profile.properties[key] == nil && shape.properties[property] != nil
            let name = labels.contains(property) || isSpelledElsewhere ? Name.Free(taken: labels.union(taken))(property) : property
            labels.insert(name)
            if encoding.isForm, let prefix = Shape(schema).prefix {
                fields.append(Field(key: key, name: name, type: "[String: String]", optional: false, prefix: prefix, isSensitive: shape.isSensitive || isSensitive))
                continue
            }
            if let wrapper = json[key] {
                let isDeclared = Name.Clash.declared(by: encoding).contains(Name(key).type)
                let type = try type(schema, named: isDeclared ? "\(key)Value" : key, in: full, .json, &body, &used)
                let optional = try schemas.nullable(schema) || !shape.required.contains(key)
                let encoded = "\(wrapper)<\(type)>"
                fields.append(Field(key: key, name: name, type: encoded, optional: optional, isSensitive: shape.isSensitive || isSensitive))
                continue
            }
            if let constant = try constant(key, of: shape, in: full, encoding, &body, &used) {
                fields.append(Field(key: key, name: name, type: constant.type, optional: false, constant: constant.name))
                continue
            }
            var type = try type(schema, named: profile.properties[key] ?? key, in: full, encoding, &body, &used)
            if try isBoxed(schema) {
                type = "\(space).\(encoding.box)<\(type)>"
            }
            if joined.contains(key), type.hasPrefix("["), !type.hasPrefix("[String: ") {
                type = "\(space).Joined<\(type.dropFirst().dropLast())>"
            }
            let nullable = try schemas.nullable(schema)
            let isRequired = shape.required.contains(key)
            let isChange = encoding == .patch && nullable
            let optional = !isChange && (nullable || !isRequired)
            fields.append(
                Field(
                    key: key,
                    name: name,
                    type: isChange ? "JSON.Change<\(type)>" : type,
                    optional: optional,
                    isKept: isChange && !isRequired,
                    isSensitive: shape.isSensitive || isSensitive,
                    deprecation: Shape(schema).deprecation
                )
            )
        }
        let keepsRest = encoding == .xml ? try holdsRest(shape) : !encoding.isWritten
        if keepsRest, let value = shape.additional, value != .boolean(false) {
            let name = Name.Free(reserved: labels)("additional")
            var element = encoding.isJSON ? "JSON" : "String"
            if case .object(let object) = value, !object.keywords.isEmpty, try !schemas.nullable(value) {
                element = try type(value, named: name, in: full, encoding, &body, &used)
            }
            let isSensitive = try schemas.isSensitive(value)
            fields.append(Field(key: name, name: name, type: "[String: \(element)]", optional: false, isRest: true, isSensitive: shape.isSensitive || isSensitive))
        }
        return fields
    }

    private func holdsRest(_ shape: Shape) throws(OpenAPI.Error) -> Bool {
        guard !shape.properties.isEmpty else { return false }
        if let value = shape.additional, try schemas.markup(value).isBeside { return true }
        for (_, schema) in shape.properties where try !schemas.markup(schema).isAttribute { return false }
        return true
    }

    private mutating func isBoxed(_ schema: JSON_Schema) throws(OpenAPI.Error) -> Bool {
        if let owner, try loops.closes(schema, in: owner, &schemas) { return true }
        return try sizes.exceeds(schema, in: owner, &loops, &schemas)
    }

    func spelled(_ key: String) -> String { profile.properties[key] ?? Name(key).property }

    private static func reading(_ fields: [OpenAPI.Generator.Types.Field], _ encoding: Encoding) -> String {
        let parameters = fields.map { Parameter(label: Name.escaped($0.name), type: $0.type + ($0.optional ? "?" : "")) }
        let silence = encoding.isWritten && fields.contains { $0.deprecation != nil } ? "        \(Self.silence)\n" : ""
        var text = "\n\(silence)        private init(\(parameters.map(\.declaration).joined(separator: ", "))) {\n"
        for parameter in parameters { text += "            \(parameter.assignment)\n" }
        return text + "        }\n"
    }

    private mutating func constant(
        _ key: String,
        of shape: Shape,
        in full: String,
        _ encoding: Encoding,
        _ body: inout [String],
        _ used: inout Set<String>
    ) throws(OpenAPI.Error) -> (type: String, name: String)? {
        guard encoding != .reply, let value = try schemas.fixed(key, of: shape), encoding.isJSON || value.string != nil,
            let property = shape.properties[key], try !schemas.shape(property).isNamed
        else { return nil }
        let text = value.string ?? "\(value.bool == true)"
        let name = Self.fresh(Name(key).type, in: full, encoding, &used)
        declare(name, in: full)
        let type = "\(full).\(name)"
        let given = named(Case(key: text, name: Name(text).property), of: type, avoiding: Name.Clash.cases(encoding))
        let label = Name.escaped(given)
        if value.string != nil {
            let raw = given == text ? "" : " = \(Name.literal(text))"
            body.append("    public enum \(name): String, \(encoding.conformances), CustomStringConvertible {\n        case \(label)\(raw)\n    }\n")
            hoist(["    public var description: String { rawValue }\n"], into: type)
        } else {
            body.append("    public enum \(name): \(encoding.conformances) {\n        case \(label)\n    }\n")
            var coder = "    public static var coder: \(space).Alternatives<Self> {\n        .init(\n"
            coder += "            read: { (json: JSON) throws(JSON.Error) in\n"
            coder += "                guard json == .bool(\(text)) else { throw .typeMismatch(expected: \"\(text)\", got: \"another value\") }\n"
            coder += "                return .\(label)\n            },\n"
            coder += "            write: { (_: Self) throws(JSON.Error) in .bool(\(text)) }\n        )\n    }\n"
            hoist([coder], into: type)
        }
        return (type, label)
    }

    mutating func upload(
        _ name: String,
        _ shape: Shape,
        files: [(name: String, isList: Bool)],
        in holder: String,
        _ encoding: Encoding,
        json: [String: Bool] = [:]
    ) throws(OpenAPI.Error) -> Record {
        let full = "\(holder).\(name)"
        declare(name, in: holder)
        var rest = shape
        for file in files {
            hold(file.name, of: shape)
            keys.insert(file.name)
            rest.properties[file.name] = nil
        }
        let values = try record("Values", rest, in: full, encoding, json: json.filter(\.value).mapValues { _ in "\(space).Encoded" })
        var labels = Set(values.parameters.map { $0.label.substituting("`", with: "") }).union(["values", "files", "partName", "sent"])
        let parts = files.map { file in
            let name = Name.Free(reserved: labels)(spelled(file.name))
            labels.insert(name)
            let pattern = OpenAPI.Generator.PartPattern(file.name)
            let optional = (pattern != nil || !file.isList) && !shape.required.contains(file.name)
            return (key: file.name, label: Name.escaped(name), optional: optional, isList: file.isList && pattern == nil, pattern: pattern)
        }
        let file = "HTTP.Body.Multipart.File"
        let declarations = parts.map { part in
            if part.pattern != nil {
                return Parameter(label: part.label, type: "[String: \(file)]", initial: part.optional ? " = [:]" : "")
            }
            return Parameter(
                label: part.label,
                type: part.isList ? "[\(file)]" : "\(file)\(part.optional ? "?" : "")",
                initial: part.isList ? " = []" : part.optional ? " = nil" : ""
            )
        }
        let isDefaulted = { (parameter: Parameter) in !parameter.initial.isEmpty }
        let all = declarations + values.parameters
        let parameters = all.filter { !isDefaulted($0) } + all.filter(isDefaulted)
        var text = "    public struct \(name): Hashable, Sendable, HTTP.Body.Multipart.Upload {\n"
        for parameter in parameters { text += "        public var \(parameter.property)\n" }
        text += try initializer(parameters, of: rest)
        text += "        }\n    }\n"
        var members = "    public init?(values: Values, files: [String: [\(file)]]) {\n"
        for part in parts where !part.optional && !part.isList && part.pattern == nil {
            members += "        guard let \(Name.local(part.label)) = files[\(Name.literal(part.key))]?.first else { return nil }\n"
        }
        let families = parts.compactMap { part in part.pattern.map { (label: part.label, optional: part.optional, pattern: $0) } }
        if !families.isEmpty {
            for family in families { members += "        var \(Name.local(family.label)): [String: \(file)] = [:]\n" }
            members += "        for (partName, sent) in files {\n"
            let named = parts.filter { $0.pattern == nil }.map { "partName != \(Name.literal($0.key))" }
            members += "            guard \((["let sent = sent.first"] + named).joined(separator: ", ")) else { continue }\n"
            let narrowest = families.enumerated().sorted { first, second in
                (first.element.pattern.weight, second.offset) > (second.element.pattern.weight, first.offset)
            }
            for (index, family) in narrowest.map(\.element).enumerated() {
                members += "            \(index == 0 ? "" : "} else ")if \(family.pattern.condition(on: "partName")) {\n"
                members += "                \(Name.local(family.label))[partName] = sent\n"
            }
            members += "            }\n        }\n"
            for family in families where !family.optional {
                members += "        guard !\(Name.local(family.label)).isEmpty else { return nil }\n"
            }
        }
        var filed: [String: (key: String, optional: Bool, isList: Bool, isFamily: Bool)] = [:]
        for part in parts { filed[part.label] = (part.key, part.optional, part.isList, part.pattern != nil) }
        let arguments = parameters.map { parameter in
            guard let part = filed[parameter.label] else {
                return parameter.argument(of: "values")
            }
            if part.isFamily { return "\(Name.argument(parameter.label)): \(Name.local(parameter.label))" }
            if part.isList { return "\(Name.argument(parameter.label)): files[\(Name.literal(part.key))] ?? []" }
            return "\(Name.argument(parameter.label)): \(part.optional ? "files[\(Name.literal(part.key))]?.first" : Name.local(parameter.label))"
        }
        members += "        self.init(\(arguments.joined(separator: ", ")))\n    }\n\n"
        let held = values.parameters.map { "\(Name.argument($0.label)): \(Name.member($0.label))" }.joined(separator: ", ")
        members += "    public var values: Values { .init(\(held)) }\n\n"
        members += "    public var files: [String: [\(file)]] {\n"
        members += parts.isEmpty ? "        [:]\n" : "        var parts: [String: [\(file)]] = [:]\n"
        for part in parts {
            let key = Name.literal(part.key)
            if part.pattern != nil {
                members += "        for (partName, sent) in \(Name.member(part.label)) { parts[partName] = [sent] }\n"
            } else if part.isList {
                members += "        if !\(Name.member(part.label)).isEmpty { parts[\(key)] = \(Name.member(part.label)) }\n"
            } else if part.optional {
                members += "        parts[\(key)] = \(Name.member(part.label)).map { [$0] }\n"
            } else {
                members += "        parts[\(key)] = [\(Name.member(part.label))]\n"
            }
        }
        members += parts.isEmpty ? "    }\n" : "        return parts\n    }\n"
        let typed = shape.properties.names.filter { json[$0] != nil }.map { "\(Name.literal($0)): \"application/json\"" }
        if !typed.isEmpty { members += "\n    public static var contentTypes: [String: String] { [\(typed.joined(separator: ", "))] }\n" }
        hoist([members, values.text], into: full)
        conceal(parameters, in: full)
        return Record(text: text, parameters: parameters)
    }

    mutating func headers(
        _ name: String,
        _ parameters: [OpenAPI.Parameter],
        in holder: String,
        _ encoding: Encoding = .form(.repeated)
    ) throws(OpenAPI.Error) -> Record {
        let full = "\(holder).\(name)"
        declare(name, in: holder)
        var exact = Shape(kinds: [.object])
        var lists: [String] = []
        var prefixes: [String] = []
        var json: [String: String] = [:]
        for parameter in parameters {
            guard !parameter.name.hasSuffix("*") else {
                prefixes.append(String(parameter.name.dropLast()))
                continue
            }
            if parameter.required == true { exact.required.append(parameter.name) }
            if let schema = parameter.json {
                json[parameter.name] = "JSON.Text"
                exact.properties[parameter.name] = schema
                continue
            }
            let (schema, isList) = try header(parameter.schema)
            exact.properties[parameter.name] = schema
            if isList { lists.append(parameter.name) }
        }
        let values = try record("Values", exact, in: full, encoding, json: json)
        let wrapped = Set(values.fields.filter { json[$0.key] != nil }.map { Name.escaped($0.name) })
        let own = ["values", "prefixed", "names", "lists", "prefixes"]
        var labels = Set(values.parameters.map { $0.label.substituting("`", with: "") }).union(own)
        let fields = prefixes.map { prefix in
            let family = prefix + "*"
            keys.insert(family)
            let name = Name.Free(reserved: labels, word: "Fields")(profile.properties[family] ?? Name(prefix).property)
            labels.insert(name)
            return (prefix: prefix, label: Name.escaped(name))
        }
        let parameters =
            values.parameters.map { wrapped.contains($0.label) ? $0.unwrapped(from: "JSON.Text") : $0 }
            + fields.map { Parameter(label: $0.label, type: "[String: String]", initial: " = [:]") }
        let list = { (texts: [String]) in "[" + texts.map(Name.literal).joined(separator: ", ") + "]" }
        var text = "    public struct \(name): Hashable, Sendable, HTTP.Header.Record {\n"
        for parameter in parameters { text += "        public var \(parameter.property)\n" }
        text += try initializer(parameters, of: exact)
        text += "        }\n    }\n"
        var members = "    public static var names: [String] { \(list(exact.properties.names)) }\n"
        members += "    public static var lists: [String] { \(list(lists)) }\n"
        members += "    public static var prefixes: [String] { \(list(prefixes)) }\n\n"
        let arguments =
            values.parameters.map { parameter in
                parameter.argument(of: "values") + (wrapped.contains(parameter.label) ? (parameter.type.hasSuffix("?") ? "?.value" : ".value") : "")
            }
            + fields.map { "\(Name.argument($0.label)): prefixed[\(Name.literal($0.prefix))] ?? [:]" }
        members += "    public init(values: Values, prefixed: [String: [String: String]]) {\n"
        members += "        self.init(\(arguments.joined(separator: ", ")))\n    }\n\n"
        let held = values.parameters.map { parameter in
            let member = Name.member(parameter.label)
            guard wrapped.contains(parameter.label) else { return "\(Name.argument(parameter.label)): \(member)" }
            return "\(Name.argument(parameter.label)): \(parameter.type.hasSuffix("?") ? "\(member).map { .init($0) }" : ".init(\(member))")"
        }.joined(separator: ", ")
        members += "    public var values: Values { .init(\(held)) }\n\n"
        let dictionary = fields.map { "\(Name.literal($0.prefix)): \(Name.member($0.label))" }.joined(separator: ", ")
        members += "    public var prefixed: [String: [String: String]] { [\(fields.isEmpty ? ":" : dictionary)] }\n"
        hoist([members, values.text], into: full)
        conceal(parameters, in: full)
        return Record(text: text, parameters: parameters)
    }

    private mutating func header(_ schema: JSON_Schema?) throws(OpenAPI.Error) -> (JSON_Schema, isList: Bool) {
        let text = JSON_Schema.object(JSON_Schema.Object([.type(.one(.string))]))
        guard let schema else { return (text, false) }
        let shape = try schemas.shape(schema)
        switch shape.kind {
        case .object: return (text, false)

        case .array:
            guard let items = shape.items else { return (schema, true) }
            let kind = try schemas.kind(items)
            guard kind == .object || kind == .array else { return (schema, true) }
            return (JSON_Schema.object(JSON_Schema.Object([.type(.one(.array)), .items(text)])), true)

        default: return (schema, false)
        }
    }

    mutating func enumeration(
        _ name: String,
        _ values: [String],
        _ deprecations: [String: String],
        in holder: String,
        _ encoding: Encoding
    ) -> String {
        declare(name, in: holder)
        let full = "\(holder).\(name)"
        let keepsOther = encoding.keepsOther && record.cases[full]?.contains { $0.element == "other" } == false
        let clashes = Name.Clash.cases(encoding).union(keepsOther ? ["other"] : [])
        let names = named(values.map { Case(key: $0, name: Name($0).property) }, of: full, avoiding: clashes)
        let cases = Array(zip(names, values))
        guard encoding.keepsOther else {
            let lines = cases.map { name, value in
                "        case \(Name.escaped(name))\(name == value ? "" : " = \(Name.literal(value))")\n"
            }
            hoist(["    public var description: String { rawValue }\n"], into: full)
            return "    public enum \(name): String, \(encoding.conformances), CustomStringConvertible {\n\(lines.joined())    }\n"
        }
        let other = Name.Free(reserved: Set(names))("other")
        var text = "    public enum \(name): \(encoding.conformances), RawRepresentable, CustomStringConvertible {\n"
        let marks = encoding.isWritten ? deprecations : [:]
        for (name, value) in cases {
            if let reason = marks[value] { text += "        \(Self.mark(reason))\n" }
            text += "        case \(Name.escaped(name))\n"
        }
        let silence = values.contains { marks[$0] != nil } ? "    \(Self.silence)\n" : ""
        text += "        case \(other)(String)\n    }\n"
        var members = silence + "    public init(rawValue: String) {\n        self =\n            switch rawValue {\n"
        for (name, value) in cases { members += "            case \(Name.literal(value)): .\(Name.escaped(name))\n" }
        members += "            default: .\(other)(rawValue)\n            }\n    }\n\n"
        members += "    public var rawValue: String { description }\n\n"
        members += silence + "    public var description: String {\n        switch self {\n"
        for (name, value) in cases { members += "        case .\(Name.escaped(name)): \(Name.literal(value))\n" }
        members += "        case .\(other)(let value): value\n        }\n    }\n"
        hoist([members], into: full)
        return text
    }
}
