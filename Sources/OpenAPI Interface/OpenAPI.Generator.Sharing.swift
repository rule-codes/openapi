import JSON_Schema

extension OpenAPI.Generator {

    struct Sharing {

        let recorded: Set<String>

        private var places: [JSON_Schema: [String]] = [:]

        private var hints: [JSON_Schema: String] = [:]

        private var keys: [JSON_Schema: String] = [:]

        private var components: OpenAPI.Map<JSON_Schema> = [:]

        private var suggested: [String: String] = [:]

        private var isCounting = true

        init(recorded: [String]) {
            self.recorded = Set(
                recorded.map { key in
                    guard key.hasSuffix(")"), let halves = OpenAPI.Generator.Halves(key, atLast: "(") else { return key }
                    return String(halves.before.dropLast())
                }
            )
        }
    }
}

extension OpenAPI.Generator.Sharing {

    mutating func applied(to document: OpenAPI.Document) -> (document: OpenAPI.Document, names: [String: String]) {
        _ = walked(document)
        isCounting = false
        var shared = walked(document)
        guard !components.isEmpty else { return (shared, suggested) }
        var all = shared.components ?? OpenAPI.Components()
        var schemas = all.schemas ?? [:]
        for (name, schema) in components { schemas[name] = schema }
        all.schemas = schemas
        shared.components = all
        return (shared, suggested)
    }

    private mutating func walked(_ document: OpenAPI.Document) -> OpenAPI.Document {
        var document = document
        if var schemas = document.components?.schemas {
            for (name, schema) in schemas {
                schemas[name] = descended(schema, at: "shared components.\(name)", hint: name)
            }
            document.components?.schemas = schemas
        }
        guard var paths = document.paths else { return document }
        for (path, item) in paths.items {
            var item = item
            for method in OpenAPI.Method.allCases {
                guard var operation = item.operations[method] else { continue }
                let place = "shared \(method.rawValue) \(path)"
                let called = operation.identifier ?? "\(method.rawValue) \(path)"
                if case .inline(var body)? = operation.body {
                    body.content = walked(body.content, at: "\(place) request", hint: "\(called) Request", isNamed: false)
                    operation.body = .inline(body)
                }
                if var responses = operation.responses {
                    var statuses = responses.statuses
                    for (status, reply) in statuses {
                        statuses[status] = walked(reply, at: "\(place) \(status)", hint: "\(called) Reply")
                    }
                    responses.statuses = statuses
                    responses.default = responses.default.map { walked($0, at: "\(place) default", hint: "\(called) Reply") }
                    operation.responses = responses
                }
                item.operations[method] = operation
            }
            paths.items[path] = item
        }
        document.paths = paths
        return document
    }

    private mutating func walked(
        _ reply: OpenAPI.Component<OpenAPI.Response>,
        at place: String,
        hint: String
    ) -> OpenAPI.Component<OpenAPI.Response> {
        guard case .inline(var response) = reply, let content = response.content else { return reply }
        response.content = walked(content, at: place, hint: hint, isNamed: true)
        return .inline(response)
    }

    private mutating func walked(
        _ content: OpenAPI.Map<OpenAPI.Media>,
        at place: String,
        hint: String,
        isNamed: Bool
    ) -> OpenAPI.Map<OpenAPI.Media> {
        var content = content
        for (type, media) in content where type.contains("json") {
            guard let schema = media.schema else { continue }
            var media = media
            let at = "\(place) \(type)"
            media.schema = isNamed ? visited(schema, at: at, hint: hint) : descended(schema, at: at, hint: hint)
            content[type] = media
        }
        return content
    }

    private mutating func visited(_ schema: JSON_Schema, at place: String, hint: String) -> JSON_Schema {
        guard Self.isShareable(schema) else { return descended(schema, at: place, hint: hint) }
        let identity = Self.bare(schema)
        if isCounting {
            let isFirst = places[identity] == nil
            places[identity, default: []].append(place)
            guard isFirst else { return schema }
            hints[identity] = hint
            _ = descended(schema, at: place, hint: hint)
            return schema
        }
        guard let found = places[identity], found.count > 1, let first = found.first else { return descended(schema, at: place, hint: hint) }
        if let key = keys[identity] { return OpenAPI.Generator.Schemas.named(key) }
        let key = found.first(where: recorded.contains) ?? first
        keys[identity] = key
        suggested[key] = hints[identity]
        components[key] = descended(schema, at: place, hint: hint)
        return OpenAPI.Generator.Schemas.named(key)
    }

    private mutating func descended(_ schema: JSON_Schema, at place: String, hint: String) -> JSON_Schema {
        guard case .object(var object) = schema else { return schema }
        object.keywords = object.keywords.map { keyword in
            switch keyword {
            case .properties(var members):
                for index in members.indices {
                    let name = members[index].name
                    members[index].schema = visited(members[index].schema, at: "\(place).\(name)", hint: name)
                }
                return .properties(members)

            case .items(let items):
                return .items(visited(items, at: "\(place)[]", hint: hint))

            case .additionalProperties(let value):
                return .additionalProperties(visited(value, at: "\(place).*", hint: hint))

            case .allOf(let parts):
                return .allOf(parts.enumerated().map { descended($0.element, at: "\(place)&\($0.offset)", hint: hint) })

            case .anyOf(let members):
                return .anyOf(chosen(members, at: "\(place)|", hint: hint))

            case .oneOf(let members):
                return .oneOf(chosen(members, at: "\(place)^", hint: hint))

            default:
                return keyword
            }
        }
        return .object(object)
    }

    private mutating func chosen(_ members: [JSON_Schema], at place: String, hint: String) -> [JSON_Schema] {
        let isChoice = members.count { !Self.isNull($0) } > 1
        return members.enumerated().map { index, member in
            let at = "\(place)\(index)"
            return isChoice ? descended(member, at: at, hint: hint) : visited(member, at: at, hint: hint)
        }
    }

    private static func isShareable(_ schema: JSON_Schema) -> Bool {
        guard case .object(let object) = schema else { return false }
        return object.keywords.contains { keyword in
            switch keyword {
            case .properties(let members): !members.isEmpty

            case .anyOf(let members), .oneOf(let members):
                members.count { !isNull($0) } > 1 && members.contains(where: isShareable)

            default: false
            }
        }
    }

    private static func isNull(_ schema: JSON_Schema) -> Bool {
        guard case .object(let object) = schema else { return false }
        return object.keywords.contains(.type(.one(.null)))
    }

    private static func bare(_ schema: JSON_Schema) -> JSON_Schema {
        guard case .object(var object) = schema else { return schema }
        let kept = object.keywords.compactMap { keyword -> JSON_Schema.Keyword? in
            switch keyword {
            case .description, .examples, .comment, .other("example", _): nil

            case .properties(let members):
                .properties(
                    members.map { member in
                        var member = member
                        member.schema = bare(member.schema)
                        return member
                    }.sorted { $0.name < $1.name }
                )

            case .required(let names): .required(names.sorted())
            case .items(let items): .items(bare(items))
            case .additionalProperties(let value): .additionalProperties(bare(value))
            case .allOf(let parts): .allOf(parts.map(bare))
            case .anyOf(let members): .anyOf(members.map(bare))
            case .oneOf(let members): .oneOf(members.map(bare))
            default: keyword
            }
        }
        object.keywords = kept.sorted { $0.name < $1.name }
        return .object(object)
    }
}
