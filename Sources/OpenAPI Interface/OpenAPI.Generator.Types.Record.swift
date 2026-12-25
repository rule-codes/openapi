extension OpenAPI.Generator.Types {

    struct Record {
        let text: String
        let parameters: [(label: String, declaration: String)]
    }
}

extension OpenAPI.Generator.Types {

    mutating func record(
        _ name: String,
        _ shape: Shape,
        in holder: String,
        _ encoding: Encoding,
        joined: Set<String> = []
    ) throws(OpenAPI.Error) -> Record {
        let full = "\(holder).\(name)"
        declare(name, in: holder)
        var body: [String] = []
        let all = try fields(shape, in: full, encoding, joined, &body)
        let defaulted = { (field: OpenAPI.Generator.Types.Field) in field.isRest || field.prefix != nil }
        let fields = all.filter { !$0.optional && !defaulted($0) } + all.filter(\.optional) + all.filter(defaulted)
        var text = encoding.attribute.map { "    \($0)\n" } ?? ""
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
            let binding = field.constant == nil ? "var" : "let"
            text += "        public \(binding) \(Name.escaped(field.name)): \(field.type)\(field.optional ? "?" : "")\n"
        }
        let parameters = fields.filter { $0.constant == nil }.map { field in
            let label = Name.escaped(field.name)
            let value = defaulted(field) ? " = [:]" : field.optional ? "? = nil" : ""
            return (label: label, declaration: "\(Name.argument(label)): \(field.type)\(value)")
        }
        text += "\n        public init(" + parameters.map(\.declaration).joined(separator: ", ") + ") {\n"
        for parameter in parameters { text += "            self.\(parameter.label) = \(parameter.label)\n" }
        for field in fields {
            if let constant = field.constant { text += "            self.\(Name.escaped(field.name)) = .\(constant)\n" }
        }
        text += "        }\n"
        if fields.contains(where: { $0.constant != nil }) { text += Self.reading(fields) }
        text += "    }\n"
        hoist((encoding.isWritten ? [try coding(fields, of: shape, encoding)] : []) + body, into: full)
        return Record(text: text, parameters: parameters)
    }

    private mutating func fields(
        _ shape: Shape,
        in full: String,
        _ encoding: Encoding,
        _ joined: Set<String>,
        _ body: inout [String]
    ) throws(OpenAPI.Error) -> [Field] {
        var fields: [Field] = []
        var labels: Set<String> = []
        var used: Set<String> = []
        for (key, schema) in shape.properties {
            hold(key, of: shape)
            var name = Name(key).property
            while labels.contains(name) { name += "Value" }
            labels.insert(name)
            if encoding.isForm, let prefix = Shape(schema).prefix {
                fields.append(Field(key: key, name: name, type: "[String: String]", optional: false, prefix: prefix))
                continue
            }
            if let constant = try constant(key, of: shape, in: full, encoding, &body, &used) {
                fields.append(Field(key: key, name: name, type: constant.type, optional: false, constant: constant.name))
                continue
            }
            var type = try type(schema, named: key, in: full, encoding, &body, &used)
            if !encoding.isForm, let owner, try loops.closes(schema, in: owner, &schemas) {
                type = "\(space).\(encoding == .xml ? "Nested" : "Indirect")<\(type)>"
            }
            if joined.contains(key), type.hasPrefix("["), !type.hasPrefix("[String: ") {
                type = "\(space).Joined<\(type.dropFirst().dropLast())>"
            }
            let nullable = try schemas.nullable(schema)
            let optional = nullable || !shape.required.contains(key)
            fields.append(Field(key: key, name: name, type: type, optional: optional))
        }
        if !encoding.isWritten, let value = shape.additional, value != .boolean(false) {
            var name = "additional"
            while labels.contains(name) { name += "Value" }
            var element = encoding.isForm ? "String" : "JSON"
            if case .object(let object) = value, !object.keywords.isEmpty, try !schemas.nullable(value) {
                element = try type(value, named: name, in: full, encoding, &body, &used)
            }
            fields.append(Field(key: name, name: name, type: "[String: \(element)]", optional: false, isRest: true))
        }
        return fields
    }

    private static func reading(_ fields: [OpenAPI.Generator.Types.Field]) -> String {
        let declarations = fields.map { "\(Name.argument(Name.escaped($0.name))): \($0.type)\($0.optional ? "?" : "")" }
        var text = "\n        private init(\(declarations.joined(separator: ", "))) {\n"
        for field in fields { text += "            self.\(Name.escaped(field.name)) = \(Name.escaped(field.name))\n" }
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
        guard encoding != .reply, let value = try schemas.fixed(key, of: shape), encoding == .json || value.string != nil else { return nil }
        let text = value.string ?? "\(value.bool == true)"
        let name = Self.fresh(Name(key).type, in: full, &used)
        declare(name, in: full)
        let type = "\(full).\(name)"
        let label = Name.escaped(Name.caseName(text))
        if value.string != nil {
            let raw = Name.caseName(text) == text ? "" : " = \(Name.literal(text))"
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
        _ encoding: Encoding
    ) throws(OpenAPI.Error) -> Record {
        let full = "\(holder).\(name)"
        declare(name, in: holder)
        var rest = shape
        for file in files {
            hold(file.name, of: shape)
            rest.properties[file.name] = nil
        }
        let filedNames = Set(files.map(\.name))
        rest.required.removeAll(where: filedNames.contains)
        let values = try record("Values", rest, in: full, encoding)
        var labels = Set(values.parameters.map(\.label)).union(["values", "files"])
        let parts = files.map { file in
            var name = Name(file.name).property
            while labels.contains(Name.escaped(name)) { name += "Value" }
            labels.insert(Name.escaped(name))
            return (key: file.name, label: Name.escaped(name), optional: !file.isList && !shape.required.contains(file.name), isList: file.isList)
        }
        let file = "HTTP.Body.Multipart.File"
        let declarations = parts.map { part in
            (
                label: part.label,
                declaration: part.isList ? "\(Name.argument(part.label)): [\(file)] = []" : "\(Name.argument(part.label)): \(file)\(part.optional ? "? = nil" : "")"
            )
        }
        let isDefaulted = { (parameter: (label: String, declaration: String)) in
            parameter.declaration.hasSuffix(" = nil") || parameter.declaration.hasSuffix(" = []") || parameter.declaration.hasSuffix(" = [:]")
        }
        let all = declarations + values.parameters
        let parameters = all.filter { !isDefaulted($0) } + all.filter(isDefaulted)
        var text = "    public struct \(name): Hashable, Sendable, HTTP.Body.Multipart.Upload {\n"
        for parameter in parameters {
            let property = parameter.declaration.replacing(" = nil", with: "").replacing(" = []", with: "").replacing(" = [:]", with: "")
            text += "        public var \(property)\n"
        }
        text += "\n        public init(" + parameters.map(\.declaration).joined(separator: ", ") + ") {\n"
        for parameter in parameters { text += "            self.\(parameter.label) = \(parameter.label)\n" }
        text += "        }\n    }\n"
        var members = "    public init?(values: Values, files: [String: [\(file)]]) {\n"
        for part in parts where !part.optional && !part.isList {
            members += "        guard let \(part.label) = files[\(Name.literal(part.key))]?.first else { return nil }\n"
        }
        let filed = [String: (key: String, optional: Bool, isList: Bool)](
            parts.map { ($0.label, ($0.key, $0.optional, $0.isList)) },
            uniquingKeysWith: { first, _ in first }
        )
        let arguments = parameters.map { parameter in
            guard let part = filed[parameter.label] else {
                return "\(Name.argument(parameter.label)): values.\(parameter.label)"
            }
            if part.isList { return "\(Name.argument(parameter.label)): files[\(Name.literal(part.key))] ?? []" }
            return "\(Name.argument(parameter.label)): \(part.optional ? "files[\(Name.literal(part.key))]?.first" : parameter.label)"
        }
        members += "        self.init(\(arguments.joined(separator: ", ")))\n    }\n\n"
        let held = values.parameters.map { "\(Name.argument($0.label)): \($0.label)" }.joined(separator: ", ")
        members += "    public var values: Values { .init(\(held)) }\n\n"
        members += "    public var files: [String: [\(file)]] {\n"
        members += "        \(parts.isEmpty ? "let" : "var") parts: [String: [\(file)]] = [:]\n"
        for part in parts {
            let key = Name.literal(part.key)
            if part.isList {
                members += "        if !\(part.label).isEmpty { parts[\(key)] = \(part.label) }\n"
            } else if part.optional {
                members += "        parts[\(key)] = \(part.label).map { [$0] }\n"
            } else {
                members += "        parts[\(key)] = [\(part.label)]\n"
            }
        }
        members += "        return parts\n    }\n"
        hoist([members, values.text], into: full)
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
        for parameter in parameters {
            guard !parameter.name.hasSuffix("*") else {
                prefixes.append(String(parameter.name.dropLast()))
                continue
            }
            let (schema, isList) = try header(parameter.schema)
            exact.properties[parameter.name] = schema
            if parameter.required == true { exact.required.append(parameter.name) }
            if isList { lists.append(parameter.name) }
        }
        let values = try record("Values", exact, in: full, encoding)
        var labels = Set(values.parameters.map(\.label)).union(["values", "prefixed", "names", "lists", "prefixes"])
        let fields = prefixes.map { prefix in
            var name = Name(prefix).property
            while labels.contains(Name.escaped(name)) { name += "Fields" }
            labels.insert(Name.escaped(name))
            return (prefix: prefix, label: Name.escaped(name))
        }
        let parameters =
            values.parameters
            + fields.map { (label: $0.label, declaration: "\(Name.argument($0.label)): [String: String] = [:]") }
        let list = { (texts: [String]) in "[" + texts.map(Name.literal).joined(separator: ", ") + "]" }
        var text = "    public struct \(name): Hashable, Sendable, HTTP.Header.Record {\n"
        for parameter in parameters {
            let property = parameter.declaration.replacing(" = nil", with: "").replacing(" = [:]", with: "")
            text += "        public var \(property)\n"
        }
        text += "\n        public init(" + parameters.map(\.declaration).joined(separator: ", ") + ") {\n"
        for parameter in parameters { text += "            self.\(parameter.label) = \(parameter.label)\n" }
        text += "        }\n    }\n"
        var members = "    public static var names: [String] { \(list(exact.properties.names)) }\n"
        members += "    public static var lists: [String] { \(list(lists)) }\n"
        members += "    public static var prefixes: [String] { \(list(prefixes)) }\n\n"
        let arguments =
            values.parameters.map { "\(Name.argument($0.label)): values.\($0.label)" }
            + fields.map { "\(Name.argument($0.label)): prefixed[\(Name.literal($0.prefix))] ?? [:]" }
        members += "    public init(values: Values, prefixed: [String: [String: String]]) {\n"
        members += "        self.init(\(arguments.joined(separator: ", ")))\n    }\n\n"
        let held = values.parameters.map { "\(Name.argument($0.label)): \($0.label)" }.joined(separator: ", ")
        members += "    public var values: Values { .init(\(held)) }\n\n"
        let dictionary = fields.map { "\(Name.literal($0.prefix)): \($0.label)" }.joined(separator: ", ")
        members += "    public var prefixed: [String: [String: String]] { [\(fields.isEmpty ? ":" : dictionary)] }\n"
        hoist([members, values.text], into: full)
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

    mutating func enumeration(_ name: String, _ cases: OpenAPI.Map<String>, in holder: String, _ encoding: Encoding) -> String {
        declare(name, in: holder)
        let full = "\(holder).\(name)"
        guard encoding.keepsOther else {
            let lines = cases.map { name, value in
                "        case \(Name.escaped(name))\(name == value ? "" : " = \(Name.literal(value))")\n"
            }
            hoist(["    public var description: String { rawValue }\n"], into: full)
            return "    public enum \(name): String, \(encoding.conformances), CustomStringConvertible {\n\(lines.joined())    }\n"
        }
        var other = "other"
        while cases[other] != nil { other += "Value" }
        var text = "    public enum \(name): \(encoding.conformances), RawRepresentable, CustomStringConvertible {\n"
        for (name, _) in cases { text += "        case \(Name.escaped(name))\n" }
        text += "        case \(other)(String)\n    }\n"
        var members = "    public init(rawValue: String) {\n        self =\n            switch rawValue {\n"
        for (name, value) in cases { members += "            case \(Name.literal(value)): .\(Name.escaped(name))\n" }
        members += "            default: .\(other)(rawValue)\n            }\n    }\n\n"
        members += "    public var rawValue: String { description }\n\n"
        members += "    public var description: String {\n        switch self {\n"
        for (name, value) in cases { members += "        case .\(Name.escaped(name)): \(Name.literal(value))\n" }
        members += "        case .\(other)(let value): value\n        }\n    }\n"
        hoist([members], into: full)
        return text
    }
}
