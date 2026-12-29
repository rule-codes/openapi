import GraphQL

extension OpenAPI.Generator {

    struct Queries {

        let schema: GraphQL.Schema

        let profile: Profile

        let stated: Profile.Queries

        private let taken: Set<String>

        private(set) var names: [String: String] = [:]

        private(set) var files: OpenAPI.Map<String> = [:]

        private(set) var calls: OpenAPI.Map<String> = [:]

        private(set) var refusals: [Refusal] = []

        private(set) var asked: OpenAPI.Map<String> = [:]

        private(set) var left: OpenAPI.Map<String> = [:]

        private(set) var described: [Entry] = []
    }
}

extension OpenAPI.Generator.Queries {

    typealias Name = OpenAPI.Generator.Name
    typealias Types = OpenAPI.Generator.Types
    typealias Value = IETF.RFC.`8259`.Value

    static let runtime = "GraphQL_Interface"

    init(_ schema: GraphQL.Schema, _ profile: OpenAPI.Generator.Profile, _ stated: OpenAPI.Generator.Profile.Queries, beside document: OpenAPI.Document) {
        self.schema = schema
        self.profile = profile
        self.stated = stated
        taken = Set(document.components?.schemas?.names ?? [])
        for (scalar, _) in stated.scalars where schema[scalar]?.kind != .scalar {
            refusals.append(.init(kind: .scalar, entry: scalar, reason: .unknown))
        }
    }

    private func key(_ type: String) -> String { taken.contains(type) ? type + "GraphQL" : type }

    private static func object(_ members: KeyValuePairs<String, Value>) -> Value {
        .object(IETF.RFC.`8259`.Object(members.map { (key: $0.key, value: $0.value) }))
    }

    private static func list(_ values: [Value]) -> Value { .array(IETF.RFC.`8259`.Array(values)) }

    private static func form(_ enumeration: String) -> String { "GraphQL enum \(enumeration)" }
}

extension OpenAPI.Generator.Queries {

    func described(_ document: OpenAPI.Document) throws(OpenAPI.Error) -> OpenAPI.Document {
        var schemas: [(key: String, value: Value)] = []
        for type in schema.types {
            switch type.kind {
            case .scalar:
                guard let schema = stated.scalars[type.name], Self.isRecord(schema) else { continue }
                schemas.append((key(type.name), schema.value))

            case .input(let inputs): schemas.append((key(type.name), input(type, inputs)))
            case .object, .interface: schemas.append((key(type.name), plain(type)))
            case .union, .enumeration: schemas.append((key(type.name), Self.object([:])))
            }
        }
        let request = Self.object([
            "type": "object",
            "required": ["query"],
            "properties": Self.object([
                "query": ["type": "string"],
                "operationName": ["type": "string"],
                "variables": ["type": "object"],
            ]),
        ])
        let content = { (schema: Value) in Self.object(["application/json": Self.object(["schema": schema])]) }
        let post = Self.object([
            "requestBody": Self.object(["required": true, "content": content(request)]),
            "responses": Self.object(["200": Self.object(["description": "", "content": content(Self.object([:]))])]),
        ])
        let own = try OpenAPI.Document(
            Self.object([
                "openapi": "3.1.0",
                "info": ["title": .string(profile.namespace), "version": ""],
                "paths": Self.object([stated.path.description: Self.object(["post": post])]),
                "components": Self.object(["schemas": .object(IETF.RFC.`8259`.Object(schemas))]),
            ])
        )
        var document = document
        var components = document.components ?? OpenAPI.Components()
        var held = components.schemas ?? [:]
        if let given = own.components?.schemas {
            for (name, schema) in given { held[name] = schema }
        }
        components.schemas = held
        document.components = components
        var paths = document.paths ?? OpenAPI.Paths([:])
        if let given = own.paths?.items {
            for (path, item) in given { paths.items[path] = item }
        }
        document.paths = paths
        return document
    }

    private static func isRecord(_ schema: JSON_Schema) -> Bool { !OpenAPI.Generator.Shape(schema).properties.isEmpty }

    private func input(_ type: GraphQL.Definition.Named, _ inputs: [GraphQL.Definition.Input]) -> Value {
        let isChoice = type.directives.contains { $0.name == "oneOf" }
        guard isChoice, inputs.count > 1 else { return record(inputs) }
        let members = inputs.map { input in
            var member = input
            member.type = .required(input.type)
            var record = record([member])
            if var object = record.object {
                object["title"] = .string(input.name)
                record = .object(object)
            }
            return record
        }
        return Self.object(["oneOf": Self.list(members)])
    }

    private func plain(_ type: GraphQL.Definition.Named) -> Value {
        let named = profile.formats[key(type.name)]?.names ?? []
        let fields = type.fields.filter { named.contains($0.name) && !isComposite($0.type) }
        guard !fields.isEmpty else { return Self.object([:]) }
        return Self.object([
            "type": "object",
            "properties": .object(IETF.RFC.`8259`.Object(fields.map { (key: $0.name, value: value(whole: $0.type)) })),
        ])
    }

    private func record(_ inputs: [GraphQL.Definition.Input]) -> Value {
        Self.object([
            "type": "object",
            "required": Self.list(inputs.filter(\.isRequired).map { .string($0.name) }),
            "properties": .object(IETF.RFC.`8259`.Object(inputs.map { (key: $0.name, value: value(of: $0.type, isElement: false)) })),
        ])
    }

    private func value(of type: GraphQL.Reference, isElement: Bool) -> Value {
        guard case .required(let type) = type else {
            let value = value(whole: type)
            guard isElement, value.object?.isEmpty == false else { return value }
            return Self.object(["anyOf": Self.list([value, ["type": "null"]])])
        }
        return value(whole: type)
    }

    private func value(whole type: GraphQL.Reference) -> Value {
        switch type {
        case .required(let type): return value(whole: type)
        case .list(let element): return Self.object(["type": "array", "items": value(of: element, isElement: true)])

        case .named(let name):
            switch schema[name]?.kind {
            case .enumeration: return ["type": "string", "format": .string(Self.form(name))]
            case .scalar, nil: return scalar(name)
            case .object, .interface, .union, .input: return OpenAPI.Generator.Schemas.named(key(name)).value
            }
        }
    }

    private func scalar(_ name: String) -> Value {
        if let schema = stated.scalars[name] {
            return Self.isRecord(schema) ? OpenAPI.Generator.Schemas.named(key(name)).value : schema.value
        }
        return switch name {
        case "Int": ["type": "integer", "format": "int32"]
        case "Float": ["type": "number"]
        case "Boolean": ["type": "boolean"]
        case "ID", "String": ["type": "string"]
        default: Self.object([:])
        }
    }
}

extension OpenAPI.Generator.Queries {

    mutating func name(with types: inout Types) {
        for type in schema.types {
            switch type.kind {
            case .scalar, .input: continue

            case .object, .interface, .union: names[type.name] = types.claim(key(type.name))

            case .enumeration:
                if let name = types.claim(key(type.name)) {
                    names[type.name] = name
                    types.schemas.formats.append(
                        OpenAPI.Generator.Format(name: Self.form(type.name), value: "\(profile.namespace).\(name)", modules: nil, isOwn: true)
                    )
                }
            }
        }
    }

    mutating func write(with types: inout Types, _ contracts: [OpenAPI.Generator.Call], beside calls: [String]) throws(OpenAPI.Error) {
        for type in schema.types {
            switch type.kind {
            case .scalar: continue
            case .input: _ = try self.type(of: .named(type.name), at: type.name, &types)

            case .enumeration(let cases):
                if let name = names[type.name] {
                    let text = types.enumeration(name, cases.map(\.name), [:], in: profile.namespace, .json)
                    files["Types.\(name)"] = "extension \(profile.namespace) {\n\(text)}\n" + types.drain()
                }

            case .object, .interface, .union:
                if let name = names[type.name] { files["Types.\(name)"] = try composite(type, name, &types) }
            }
        }
        let key = OpenAPI.Generator.Route.key(.post, stated.path.description)
        guard let call = contracts.first(where: { $0.route.key == key }) else {
            refusals.append(.init(kind: .queries, entry: key, reason: .unknown))
            return
        }
        for kind in [GraphQL.Operation.Kind.query, .mutation] {
            if let root = schema.root(kind), let type = names[root.name] { try self.root(kind, root, type, call, beside: calls, &types) }
        }
        for field in schema.root(.subscription)?.fields ?? [] { left["subscription \(field.name)"] = "a subscription needs a connection that stays open" }
    }

    private func type(of reference: GraphQL.Reference, at name: String, _ types: inout Types) throws(OpenAPI.Error) -> String {
        try type(of: reference, as: try JSON_Schema(value(whole: reference), at: JSON_Schema.Location([name])), at: name, &types)
    }

    private func type(
        of reference: GraphQL.Reference,
        as schema: JSON_Schema,
        at name: String,
        _ types: inout Types
    ) throws(OpenAPI.Error) -> String {
        var body: [String] = []
        var used: Set<String> = []
        let type = try types.type(schema, named: name, in: profile.namespace, .json, &body, &used)
        return reference.isRequired ? type : "\(type)?"
    }
}

extension OpenAPI.Generator.Queries {

    private struct Field {

        let field: GraphQL.Definition.Field

        let name: String

        let object: String?

        let parameters: [(label: String, name: String, type: GraphQL.Reference, declaration: String)]

        let result: String

        let value: String
    }

    private func isComposite(_ type: GraphQL.Reference) -> Bool { schema[type.name]?.isComposite == true }

    private func result(
        _ field: GraphQL.Definition.Field,
        of type: GraphQL.Definition.Named,
        _ types: inout Types
    ) throws(OpenAPI.Error) -> String {
        guard profile.formats[key(type.name)]?[field.name] != nil,
            let holder = types.schemas.document.components?.schemas?[key(type.name)],
            let schema = OpenAPI.Generator.Shape(holder).properties[field.name]
        else { return try self.type(of: field.type, at: field.name, &types) }
        return try self.type(of: field.type, as: schema, at: field.name, &types)
    }

    private mutating func fields(of type: GraphQL.Definition.Named, _ name: String, _ types: inout Types) throws(OpenAPI.Error) -> [Field] {
        let cases = type.fields.map { Types.Case(key: $0.name, name: types.spelled($0.name)) }
        let given = types.named(cases, of: "\(profile.namespace).\(name)", avoiding: [])
        var fields: [Field] = []
        fields.reserveCapacity(given.count)
        for (field, given) in zip(type.fields, given) {
            types.keys.insert(field.name)
            var labels: Set<String> = ["choose"]
            var parameters: [(label: String, name: String, type: GraphQL.Reference, declaration: String)] = []
            parameters.reserveCapacity(field.arguments.count)
            for argument in field.arguments {
                types.keys.insert(argument.name)
                let label = Name.Free(taken: labels)(types.spelled(argument.name))
                labels.insert(label)
                let isRequired = argument.isRequired
                let whole = try self.type(of: isRequired ? argument.type : Self.optional(argument.type), at: argument.name, &types)
                parameters.append(
                    (Name.escaped(label), argument.name, argument.type, "\(Name.parameter(Name.escaped(label))): \(whole)\(isRequired ? "" : " = nil")")
                )
            }
            let object = isComposite(field.type) ? names[field.type.name].map { "\(profile.namespace).\($0)" } : nil
            fields.append(
                Field(
                    field: field,
                    name: Name.escaped(given),
                    object: object,
                    parameters: parameters,
                    result: object == nil ? try self.result(field, of: type, &types) : Self.wrapped("Value", as: field.type),
                    value: Self.reading(field.type)
                )
            )
        }
        return fields
    }

    private static func optional(_ type: GraphQL.Reference) -> GraphQL.Reference {
        guard case .required(let type) = type else { return type }
        return type
    }

    private static func wrapped(_ value: String, as type: GraphQL.Reference) -> String {
        let whole = if case .list(let element) = optional(type) { "[\(wrapped(value, as: element))]" } else { value }
        return type.isRequired ? whole : "\(whole)?"
    }

    private static func reading(_ type: GraphQL.Reference) -> String {
        let whole = if case .list(let element) = optional(type) { reading(element) + ".list" } else { "" }
        return type.isRequired ? whole : "\(whole).optional"
    }

    private static func written(_ type: GraphQL.Reference) -> String {
        switch type {
        case .named(let name): ".named(\(Name.literal(name)))"
        case .list(let element): ".list(\(written(element)))"
        case .required(let type): ".required(\(written(type)))"
        }
    }

    private static func choosing(_ object: String) -> String {
        "@GraphQL.Builder<\(object)> _ choose: (GraphQL.Fields<\(object)>) -> GraphQL.Choice<\(object), Value>"
    }

    private static func warning(_ directives: [GraphQL.Directive]) -> String {
        guard let directive = directives.first(where: { $0.name == "deprecated" }) else { return "" }
        let reason = (directive["reason"]?.text ?? "No longer supported").split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return "    @available(*, deprecated, message: \(Name.literal(reason)))\n"
    }

    private mutating func composite(_ type: GraphQL.Definition.Named, _ name: String, _ types: inout Types) throws(OpenAPI.Error) -> String {
        let full = "\(profile.namespace).\(name)"
        var members: [String] = []
        for field in try fields(of: type, name, &types) {
            let result = "GraphQL.Choice<\(full), \(field.result)>"
            let arguments = field.parameters.map { ".init(\(Name.literal($0.name)), \(Self.written($0.type)), \(Name.local($0.label)))" }
            let list = arguments.isEmpty ? "" : ", [\(arguments.joined(separator: ", "))]"
            let literal = Name.literal(field.field.name)
            let warning = Self.warning(field.field.directives)
            let declarations = field.parameters.map(\.declaration)
            if let object = field.object {
                let parameters = (declarations + [Self.choosing(object)]).joined(separator: ", ")
                members.append(
                    "\(warning)    public func \(field.name)<Value>(\(parameters)) -> \(result) {\n"
                        + "        .init(\(literal)\(list), choosing: choose(.init())) { $0\(field.value) }\n    }\n"
                )
            } else if declarations.isEmpty {
                members.append("\(warning)    public var \(field.name): \(result) { .init(\(literal)) }\n")
            } else {
                members.append(
                    "\(warning)    public func \(field.name)(\(declarations.joined(separator: ", "))) -> \(result) {\n        .init(\(literal)\(list))\n    }\n"
                )
            }
        }
        if case .object = type.kind {
        } else {
            for possible in schema.possible(type) {
                if let object = names[possible.name].map({ "\(profile.namespace).\($0)" }) {
                    members.append(
                        "    public func on<Value>(_: \(object).Type, \(Self.choosing(object))) -> GraphQL.Choice<\(full), Value?> {\n"
                            + "        .init(on: \(Name.literal(possible.name)), choose(.init()))\n    }\n"
                    )
                }
            }
        }
        let extended = members.isEmpty ? "" : "\nextension GraphQL.Fields<\(full)> {\n\(members.joined(separator: "\n"))}\n"
        return "extension \(profile.namespace) {\n    public enum \(name) {}\n}\n" + extended + types.drain()
    }
}

extension OpenAPI.Generator.Queries {

    private mutating func root(
        _ kind: GraphQL.Operation.Kind,
        _ root: GraphQL.Definition.Named,
        _ type: String,
        _ call: OpenAPI.Generator.Call,
        beside steps: [String],
        _ types: inout Types
    ) throws(OpenAPI.Error) {
        let taken = Set(steps.compactMap { $0.split { $0 == "." || $0 == "(" }.first.map(String.init) })
        let step = taken.contains(kind.rawValue) ? "graph" + Name.capitalized(kind.rawValue) : kind.rawValue
        let space = profile.namespace
        let holder = "\(space).Path.\(Name.capitalized(step))"
        let object = "\(space).\(type)"
        let failure = "\(space).Failure"
        var body = ""
        if let input = call.inputs.first, let fields = input.fields {
            body = "\(input.type)(" + fields.map { "\(Name.argument($0.label)): request.\($0.label)" }.joined(separator: ", ") + ")"
        }
        var members: [String] = []
        for field in try fields(of: root, type, &types) {
            let result = "GraphQL.Reply<\(field.result)>"
            let declarations = field.parameters.map(\.declaration) + (field.object.map { [Self.choosing($0)] } ?? [])
            let values = field.parameters.map { "\(Name.argument($0.label)): \(Name.local($0.label))" } + (field.object == nil ? [] : ["choose"])
            let chosen = "GraphQL.Fields<\(object)>().\(field.name)" + (values.isEmpty ? "" : "(\(values.joined(separator: ", ")))")
            asked["\(kind.rawValue) \(field.field.name)"] = chosen
            let labels = field.parameters.map { "\(Name.argument($0.label)):" }.joined() + (field.object == nil ? "" : "_:")
            let written = "\(step).\(field.name.substituting("`", with: ""))(\(labels))"
            calls["\(kind.rawValue) \(field.field.name)"] = written
            described.append(Entry(kind: kind, call: written, field: field.field))
            members.append(
                "\(Self.warning(field.field.directives))    public func \(field.name)\(field.object == nil ? "" : "<Value>")(\(declarations.joined(separator: ", ")))"
                    + " async throws(\(failure)) -> \(result) {\n"
                    + "        try await self.asked(\(chosen), named: \(Name.literal(field.field.name)))\n    }\n"
            )
        }
        files["Path.\(Name.capitalized(step))"] = """
            extension \(space).Path {
                public struct \(Name.capitalized(step)): Sendable {
                    package let contract: \(space).API
                }

                public var \(step): \(holder) { .init(contract: contract) }
            }

            extension \(holder) {
            \(members.joined(separator: "\n"))
                private func asked<Value>(_ choice: GraphQL.Choice<\(object), Value>, named name: String) async throws(\(failure)) -> GraphQL.Reply<Value> {
                    try await choice.send(.\(kind.rawValue), named: name, unwritable: .unreadable(.unprintable), unreadable: .unreadable(.malformed)) { (request: GraphQL.Request) async throws(\(failure)) in
                        try await \(call.target)(\(body))
                    }
                }
            }

            """
    }
}
