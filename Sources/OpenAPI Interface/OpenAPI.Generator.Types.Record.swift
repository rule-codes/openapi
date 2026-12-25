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
        _ encoding: Encoding
    ) throws(OpenAPI.Error) -> Record {
        let full = "\(holder).\(name)"
        declare(name, in: holder)
        var body: [String] = []
        let all = try fields(shape, in: full, encoding, &body)
        let fields = all.filter { !$0.optional && !$0.isRest } + all.filter(\.optional) + all.filter(\.isRest)
        var text = "    \(encoding.attribute)\n"
        text += "    public struct \(name): \(encoding.conformances) {\n"
        for field in fields {
            if field.isRest {
                text += "        @Rest\n"
            } else if Name.snake(field.name) != field.key {
                text += "        @Named(\(Name.literal(field.key)))\n"
            }
            text += "        public var \(Name.escaped(field.name)): \(field.type)\(field.optional ? "?" : "")\n"
        }
        let parameters = fields.map { field in
            let label = Name.escaped(field.name)
            let value = field.isRest ? " = [:]" : field.optional ? "? = nil" : ""
            return (label: label, declaration: "\(label): \(field.type)\(value)")
        }
        text += "\n        public init(" + parameters.map(\.declaration).joined(separator: ", ") + ") {\n"
        for parameter in parameters { text += "            self.\(parameter.label) = \(parameter.label)\n" }
        text += "        }\n    }\n"
        hoist(body, into: full)
        return Record(text: text, parameters: parameters)
    }

    private mutating func fields(
        _ shape: Shape,
        in full: String,
        _ encoding: Encoding,
        _ body: inout [String]
    ) throws(OpenAPI.Error) -> [Field] {
        var fields: [Field] = []
        var labels: Set<String> = []
        var used: Set<String> = []
        for (key, schema) in shape.properties {
            var name = Name(key).property
            while labels.contains(name) { name += "Value" }
            labels.insert(name)
            var type = try type(schema, named: key, in: full, encoding, &body, &used)
            if encoding == .json, let owner, try loops.closes(schema, in: owner, &schemas) { type = "\(space).Indirect<\(type)>" }
            let nullable = try schemas.nullable(schema)
            let optional = nullable || !shape.required.contains(key)
            fields.append(Field(key: key, name: name, type: type, optional: optional))
        }
        if encoding == .json, let value = shape.additional, value != .boolean(false) {
            var name = "additional"
            while labels.contains(name) { name += "Value" }
            var element = "JSON"
            if case .object(let object) = value, !object.keywords.isEmpty, try !schemas.nullable(value) {
                element = try type(value, named: name, in: full, encoding, &body, &used)
            }
            fields.append(Field(key: name, name: name, type: "[String: \(element)]", optional: false, isRest: true))
        }
        return fields
    }

    mutating func upload(
        _ name: String,
        _ shape: Shape,
        files: [String],
        in holder: String,
        _ encoding: Encoding
    ) throws(OpenAPI.Error) -> Record {
        let full = "\(holder).\(name)"
        declare(name, in: holder)
        var rest = shape
        for key in files { rest.properties[key] = nil }
        rest.required.removeAll(where: files.contains)
        let values = try record("Values", rest, in: full, encoding)
        var labels = Set(values.parameters.map(\.label)).union(["values", "files"])
        let parts = files.map { key in
            var name = Name(key).property
            while labels.contains(Name.escaped(name)) { name += "Value" }
            labels.insert(Name.escaped(name))
            return (key: key, label: Name.escaped(name), optional: !shape.required.contains(key))
        }
        let file = "HTTP.Body.Multipart.File"
        let declarations = parts.map { part in
            (label: part.label, declaration: "\(part.label): \(file)\(part.optional ? "? = nil" : "")")
        }
        let isDefaulted = { (parameter: (label: String, declaration: String)) in parameter.declaration.hasSuffix(" = nil") }
        let all = declarations + values.parameters
        let parameters = all.filter { !isDefaulted($0) } + all.filter(isDefaulted)
        var text = "    public struct \(name): Hashable, Sendable, HTTP.Body.Multipart.Upload {\n"
        for parameter in parameters { text += "        public var \(parameter.declaration.replacing(" = nil", with: ""))\n" }
        text += "\n        public init(" + parameters.map(\.declaration).joined(separator: ", ") + ") {\n"
        for parameter in parameters { text += "            self.\(parameter.label) = \(parameter.label)\n" }
        text += "        }\n\n"
        text += "        public init?(values: Values, files: [String: \(file)]) {\n"
        for part in parts where !part.optional {
            text += "            guard let \(part.label) = files[\(Name.literal(part.key))] else { return nil }\n"
        }
        let filed = [String: (key: String, optional: Bool)](
            parts.map { ($0.label, ($0.key, $0.optional)) },
            uniquingKeysWith: { first, _ in first }
        )
        let arguments = parameters.map { parameter in
            guard let part = filed[parameter.label] else {
                return "\(parameter.label): values.\(parameter.label)"
            }
            return "\(parameter.label): \(part.optional ? "files[\(Name.literal(part.key))]" : parameter.label)"
        }
        text += "            self.init(\(arguments.joined(separator: ", ")))\n        }\n\n"
        let held = values.parameters.map { "\($0.label): \($0.label)" }.joined(separator: ", ")
        text += "        public var values: Values { .init(\(held)) }\n\n"
        text += "        public var files: [String: \(file)] {\n            var parts: [String: \(file)] = [:]\n"
        for part in parts { text += "            parts[\(Name.literal(part.key))] = \(part.label)\n" }
        text += "            return parts\n        }\n\n"
        text += values.text + "    }\n"
        return Record(text: text, parameters: parameters)
    }

    static func enumeration(_ name: String, _ cases: OpenAPI.Map<String>, _ encoding: Encoding) -> String {
        guard !encoding.isForm else {
            let lines = cases.map { name, value in
                "        case \(Name.escaped(name))\(name == value ? "" : " = \(Name.literal(value))")\n"
            }
            return "    public enum \(name): String, \(encoding.conformances) {\n\(lines.joined())    }\n"
        }
        var other = "other"
        while cases[other] != nil { other += "Value" }
        var text = "    public enum \(name): \(encoding.conformances), RawRepresentable {\n"
        for (name, _) in cases { text += "        case \(Name.escaped(name))\n" }
        text += "        case \(other)(String)\n"
        text += "        public init(rawValue: String) {\n            self = switch rawValue {\n"
        for (name, value) in cases { text += "            case \(Name.literal(value)): .\(Name.escaped(name))\n" }
        text += "            default: .\(other)(rawValue)\n            }\n        }\n"
        text += "        public var rawValue: String {\n            switch self {\n"
        for (name, value) in cases { text += "            case .\(Name.escaped(name)): \(Name.literal(value))\n" }
        text += "            case .\(other)(let value): value\n            }\n        }\n    }\n"
        return text
    }
}
