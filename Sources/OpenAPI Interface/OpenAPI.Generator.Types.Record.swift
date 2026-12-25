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
        let fields = all.filter { !$0.optional } + all.filter(\.optional)
        var text = "    \(encoding.attribute)\n"
        text += "    public struct \(name): \(encoding.conformances) {\n"
        for field in fields {
            if Name.snake(field.name) != field.key { text += "        @Named(\(Name.literal(field.key)))\n" }
            text += "        public var \(Name.escaped(field.name)): \(field.type)\(field.optional ? "?" : "")\n"
        }
        let parameters = fields.map { field in
            let label = Name.escaped(field.name)
            return (label: label, declaration: "\(label): \(field.type)\(field.optional ? "? = nil" : "")")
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
        return fields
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
