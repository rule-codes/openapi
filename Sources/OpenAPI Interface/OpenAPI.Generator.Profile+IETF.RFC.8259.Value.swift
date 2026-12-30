extension OpenAPI.Generator.Profile {

    public func description(
        _ first: IETF.RFC.`8259`.Value,
        with others: [IETF.RFC.`8259`.Value] = []
    ) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        var described = others.isEmpty ? first : Self.removing(corrections, from: first)
        if let file = fileCorrections.names.first(where: { !also.contains($0) }) {
            throw .missing(file, at: JSON_Schema.Location().appending("fileCorrections"))
        }
        for (index, other) in others.enumerated() {
            var own = first["openapi"] != nil && other["swagger"] != nil ? try OpenAPI.Document(other).value : other
            let file = also.dropFirst(index).first
            if let file, let correction = fileCorrections[file] {
                own = try Self.corrected(own, by: correction, at: JSON_Schema.Location().appending("fileCorrections").appending(file))
            }
            let names = file.flatMap { renames[$0] }
            let cleaned = Self.removing(corrections, from: names.map { Self.renamed(own, by: $0) } ?? own)
            let added = Self.distinct(cleaned, beside: described, at: index)
            described = try Self.joined(described, Self.served(added, beside: described), at: JSON_Schema.Location())
        }
        if !paths.names.isEmpty { described = try placed(described) }
        if parameters != nil || headers != nil { described = try named(described) }
        if let corrections { described = try Self.corrected(described, by: corrections, at: JSON_Schema.Location()) }
        if !integers.isEmpty {
            described = try Self.stating("type", "integer", described, integers.map { $0.tokens[...] }, at: JSON_Schema.Location())
        }
        if !decimals.isEmpty {
            described = try Self.stating("format", "decimal", described, decimals.map { $0.tokens[...] }, at: JSON_Schema.Location())
        }
        if !deprecations.names.isEmpty { described = try deprecated(described) }
        described = Self.expanded(described, of: described)
        if directions { described = OpenAPI.Generator.Directions.split(described) }
        return Self.unwrapped(Self.inherited(described))
    }

    private func placed(_ value: IETF.RFC.`8259`.Value) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        guard var object = value.object else { return value }
        var held = object["paths"]?.object ?? IETF.RFC.`8259`.Object()
        var further = object["x-ms-paths"]?.object
        var taken: [(name: String, item: IETF.RFC.`8259`.Value)] = []
        for (old, new) in paths {
            guard let item = held[old] ?? further?[old] else { throw .missing(old, at: JSON_Schema.Location(["paths"])) }
            held[old] = .none
            further?[old] = .none
            taken.append((new, Self.renamed(item, from: old, to: new)))
        }
        for (name, item) in taken {
            guard let there = held[name] else {
                held[name] = item
                continue
            }
            guard var joined = there.object, let added = item.object, added.allSatisfy({ joined[$0.key] == nil }) else {
                throw .unexpected(.string(name), at: JSON_Schema.Location(["paths"]))
            }
            for member in added { joined[member.key] = member.value }
            held[name] = .object(joined)
        }
        object["paths"] = .object(held)
        if let further { object["x-ms-paths"] = further.isEmpty ? .none : .object(further) }
        return .object(object)
    }

    private static func renamed(_ item: IETF.RFC.`8259`.Value, from old: String, to new: String) -> IETF.RFC.`8259`.Value {
        guard var object = item.object, let before = OpenAPI.Path(old), let after = OpenAPI.Path(new) else { return item }
        let parts = (before.segments.flatMap(\.parts), after.segments.flatMap(\.parts))
        guard parts.0.count == parts.1.count else { return item }
        var names: [String: String] = [:]
        for case (.parameter(let name), .parameter(let given)) in zip(parts.0, parts.1) where name != given { names[name] = given }
        guard !names.isEmpty else { return item }
        for member in object {
            if member.key == "parameters" {
                object[member.key] = renamed(member.value, by: names)
            } else if var operation = member.value.object, let parameters = operation["parameters"] {
                operation["parameters"] = renamed(parameters, by: names)
                object[member.key] = .object(operation)
            }
        }
        return .object(object)
    }

    private static func renamed(_ parameters: IETF.RFC.`8259`.Value, by names: [String: String]) -> IETF.RFC.`8259`.Value {
        guard let list = parameters.array else { return parameters }
        var kept = IETF.RFC.`8259`.Array()
        for value in list {
            guard var parameter = value.object, parameter["in"]?.string == "path", let given = parameter["name"]?.string.flatMap({ names[$0] })
            else {
                kept.append(value)
                continue
            }
            parameter["name"] = .string(given)
            kept.append(.object(parameter))
        }
        return .array(kept)
    }

    private static func inherited(_ value: IETF.RFC.`8259`.Value) -> IETF.RFC.`8259`.Value {
        guard var object = value.object, var components = object["components"]?.object,
            var schemas = components["schemas"]?.object
        else { return value }
        for name in schemas.map(\.key) {
            guard let base = schemas[name]?.object, base["oneOf"] == nil, base["anyOf"] == nil,
                let mapping = base["discriminator"]?.object?["mapping"]?.object
            else { continue }
            let reference = "#/components/schemas/\(name)"
            var members: [String] = []
            for member in mapping {
                guard let text = member.value.string else { continue }
                let target = text.hasPrefix("#/components/schemas/") ? String(text.dropFirst(21)) : text
                if !members.contains(target) { members.append(target) }
            }
            guard !members.isEmpty, members.allSatisfy({ extends(schemas[$0]?.object, reference) }) else { continue }
            for other in schemas.map(\.key) {
                guard let held = schemas[other]?.object, extends(held, reference) else { continue }
                schemas[other] = .object(extended(held, without: reference, by: base))
            }
            var union = IETF.RFC.`8259`.Object()
            for member in base where annotations.contains(member.key) || member.key == "discriminator" {
                union[member.key] = member.value
            }
            var choices = IETF.RFC.`8259`.Array()
            for member in members {
                var choice = IETF.RFC.`8259`.Object()
                choice["$ref"] = .string("#/components/schemas/\(member)")
                choices.append(.object(choice))
            }
            union["oneOf"] = .array(choices)
            schemas[name] = .object(union)
        }
        components["schemas"] = .object(schemas)
        object["components"] = .object(components)
        return .object(object)
    }

    private static func extends(_ schema: IETF.RFC.`8259`.Object?, _ reference: String) -> Bool {
        guard let parts = schema?["allOf"]?.array else { return false }
        return parts.contains { $0.object?["$ref"]?.string == reference }
    }

    private static func extended(
        _ schema: IETF.RFC.`8259`.Object,
        without reference: String,
        by base: IETF.RFC.`8259`.Object
    ) -> IETF.RFC.`8259`.Object {
        var schema = schema
        var parts = IETF.RFC.`8259`.Array()
        for part in [schema["allOf"], base["allOf"]].compactMap({ $0?.array }).joined() where part.object?["$ref"]?.string != reference { parts.append(part) }
        schema["allOf"] = parts.isEmpty ? .none : .array(parts)
        var properties = schema["properties"]?.object ?? IETF.RFC.`8259`.Object()
        for member in base["properties"]?.object ?? IETF.RFC.`8259`.Object() where properties[member.key] == nil {
            properties[member.key] = member.value
        }
        schema["properties"] = .object(properties)
        var required = schema["required"]?.array ?? []
        for name in base["required"]?.array ?? [] where !required.contains(name) { required.append(name) }
        if !required.isEmpty { schema["required"] = .array(required) }
        return schema
    }

    private static func served(
        _ other: IETF.RFC.`8259`.Value,
        beside first: IETF.RFC.`8259`.Value
    ) -> IETF.RFC.`8259`.Value {
        guard var object = other.object, let servers = object["servers"], let paths = object["paths"]?.object else { return other }
        if let held = first.object?["servers"], agree(held, servers, areNames: false) { return other }
        let taken = first.object?["paths"]?.object
        var placed = IETF.RFC.`8259`.Object()
        for member in paths {
            if taken?[member.key] == nil, var item = member.value.object, item["servers"] == nil {
                item["servers"] = servers
                placed[member.key] = .object(item)
            } else {
                placed[member.key] = member.value
            }
        }
        object["paths"] = .object(placed)
        return .object(object)
    }

    private static func unwrapped(_ value: IETF.RFC.`8259`.Value) -> IETF.RFC.`8259`.Value {
        if let array = value.array {
            var elements = IETF.RFC.`8259`.Array()
            for element in array { elements.append(unwrapped(element)) }
            return .array(elements)
        }
        guard let members = value.object else { return value }
        var object = IETF.RFC.`8259`.Object()
        let wrapped = reference(wrappedBy: members)
        for member in members {
            if let wrapped, member.key == "allOf" {
                object["$ref"] = wrapped.target
            } else {
                object[member.key] = unwrapped(member.value)
            }
        }
        if let wrapped {
            for member in wrapped.beside where object[member.key] == nil { object[member.key] = unwrapped(member.value) }
        }
        return .object(object)
    }

    private static func reference(
        wrappedBy object: IETF.RFC.`8259`.Object
    ) -> (target: IETF.RFC.`8259`.Value, beside: [(key: String, value: IETF.RFC.`8259`.Value)])? {
        guard let parts = object["allOf"]?.array,
            object.allSatisfy({ $0.key == "allOf" || besideReference.contains($0.key) || $0.key == "x-state" })
        else { return nil }
        var target: IETF.RFC.`8259`.Value?
        var beside: [(key: String, value: IETF.RFC.`8259`.Value)] = []
        for part in parts {
            guard let members = part.object else { return nil }
            if members.count == 1, let found = members["$ref"], found.string != nil {
                guard target == nil else { return nil }
                target = found
            } else {
                guard members.allSatisfy({ besideReference.contains($0.key) }) else { return nil }
                beside += members.map { (key: $0.key, value: $0.value) }
            }
        }
        return target.map { ($0, beside) }
    }

    private static func removing(
        _ correction: IETF.RFC.`8259`.Value?,
        from value: IETF.RFC.`8259`.Value
    ) -> IETF.RFC.`8259`.Value {
        guard let members = correction?.object, var object = value.object else { return value }
        for member in members {
            if member.value.isNull {
                object[member.key] = .none
            } else if let held = object[member.key] {
                object[member.key] = removing(member.value, from: held)
            }
        }
        return .object(object)
    }

    private static func distinct(
        _ other: IETF.RFC.`8259`.Value,
        beside first: IETF.RFC.`8259`.Value,
        at index: Int
    ) -> IETF.RFC.`8259`.Value {
        let taken = first.object?["components"]?.object
        var described = other
        for kind in unnamed {
            guard let held = taken?[kind]?.object, let given = described.object?["components"]?.object?[kind]?.object
            else { continue }
            var names: [String: String] = [:]
            var references: [String: String] = [:]
            for member in given {
                guard let present = held[member.key], !agree(present, member.value, areNames: false) else { continue }
                let new = "\(member.key)-\(index + 2)"
                names[member.key] = new
                references["#/components/\(kind)/\(member.key)"] = "#/components/\(kind)/\(new)"
            }
            if !names.isEmpty { described = moved(referring(described, to: references), kind, by: names) }
        }
        return described
    }

    private static func moved(
        _ description: IETF.RFC.`8259`.Value,
        _ kind: String,
        by names: [String: String]
    ) -> IETF.RFC.`8259`.Value {
        guard var object = description.object, var components = object["components"]?.object,
            let held = components[kind]?.object
        else { return description }
        var moved = IETF.RFC.`8259`.Object()
        for member in held { moved[names[member.key] ?? member.key] = member.value }
        components[kind] = .object(moved)
        object["components"] = .object(components)
        return .object(object)
    }

    private static let joinable: Set<String> = ["components", "definitions", "parameters", "paths", "responses", "securityDefinitions"]

    private static func joined(
        _ first: IETF.RFC.`8259`.Value,
        _ other: IETF.RFC.`8259`.Value,
        at location: JSON_Schema.Location
    ) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        guard var object = first.object, let added = other.object else {
            guard first == other else { throw .unexpected(other, at: location) }
            return first
        }
        let depth = location.tokens.count
        for member in added {
            let place = location.appending(member.key)
            let descends =
                depth == 0
                ? joinable.contains(member.key)
                : depth == 1 && (location.description.hasSuffix("components") || location.description.hasSuffix("paths"))
            guard depth > 0 || descends else { continue }
            guard let held = object[member.key] else {
                object[member.key] = member.value
                continue
            }
            if descends {
                object[member.key] = try joined(held, member.value, at: place)
            } else {
                guard Self.agree(Self.unwrapped(held), Self.unwrapped(member.value), areNames: false)
                else { throw .unexpected(member.value, at: place) }
            }
        }
        return .object(object)
    }

    private static let annotations: Set<String> = ["description", "example", "examples", "externalDocs", "title", "x-enum"]

    private static let validations: Set<String> = ["maxItems", "maxLength", "maximum", "minLength", "minimum", "pattern"]

    private static let unnamed = ["headers", "parameters", "requestBodies", "responses"]

    private static func agree(_ first: IETF.RFC.`8259`.Value, _ other: IETF.RFC.`8259`.Value, areNames: Bool) -> Bool {
        if let first = first.object, let other = other.object {
            let ignored: Set<String> = areNames ? [] : annotations.union(validations)
            let kept = first.filter { !ignored.contains($0.key) }
            guard kept.count == other.count(where: { !ignored.contains($0.key) }) else { return false }
            return kept.allSatisfy { member in
                let isHolder = !areNames && (member.key == "properties" || member.key == "patternProperties")
                return other[member.key].map { agree(member.value, $0, areNames: isHolder) } == true
            }
        }
        if let first = first.array, let other = other.array {
            return first.count == other.count && zip(first, other).allSatisfy { agree($0, $1, areNames: false) }
        }
        return first == other
    }

    private static func renamed(
        _ description: IETF.RFC.`8259`.Value,
        by names: OpenAPI.Map<String>
    ) -> IETF.RFC.`8259`.Value {
        var references: [String: String] = [:]
        for (name, new) in names {
            references["#/components/schemas/\(name)"] = "#/components/schemas/\(new)"
            references["#/definitions/\(name)"] = "#/definitions/\(new)"
        }
        let described = moved(referring(description, to: references), "schemas", by: names.reduce(into: [:]) { $0[$1.name] = $1.element })
        guard var object = described.object else { return described }
        for kind in ["definitions", "paths"] {
            guard let held = object[kind]?.object else { continue }
            var renamed = IETF.RFC.`8259`.Object()
            for member in held { renamed[names[member.key] ?? member.key] = member.value }
            object[kind] = .object(renamed)
        }
        return .object(object)
    }

    private static func referring(
        _ value: IETF.RFC.`8259`.Value,
        to references: [String: String]
    ) -> IETF.RFC.`8259`.Value {
        if let text = value.string {
            return references[text].map { .string($0) } ?? value
        }
        if let array = value.array {
            var elements = IETF.RFC.`8259`.Array()
            for element in array { elements.append(referring(element, to: references)) }
            return .array(elements)
        }
        guard let members = value.object else { return value }
        var object = IETF.RFC.`8259`.Object()
        for member in members { object[member.key] = referring(member.value, to: references) }
        return .object(object)
    }

    private static func stating(
        _ keyword: String,
        _ word: String,
        _ value: IETF.RFC.`8259`.Value,
        _ places: [ArraySlice<String>],
        at location: JSON_Schema.Location
    ) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        var value = value
        if places.contains(where: \.isEmpty) {
            guard var schema = value.object, schema["type"]?.string == "number" else { throw .unexpected(value, at: location) }
            schema[keyword] = .string(word)
            value = .object(schema)
        }
        var members: [String: [ArraySlice<String>]] = [:]
        for place in places {
            if let name = place.first { members[name, default: []].append(place.dropFirst()) }
        }
        guard !members.isEmpty else { return value }
        if var object = value.object {
            for (name, below) in members {
                let place = location.appending(name)
                guard let held = object[name] else { throw .missing(name, at: location) }
                object[name] = try stating(keyword, word, held, below, at: place)
            }
            return .object(object)
        }
        guard let array = value.array else { throw .unexpected(value, at: location) }
        for name in members.keys {
            guard let index = Int(name), array.indices.contains(index) else { throw .missing(name, at: location) }
        }
        var elements = IETF.RFC.`8259`.Array()
        for (index, element) in array.enumerated() {
            let below = members[String(index)] ?? []
            elements.append(try below.isEmpty ? element : stating(keyword, word, element, below, at: location.appending(String(index))))
        }
        return .array(elements)
    }

    private static let besideReference = annotations.union(["default", "deprecated", "readOnly", "summary", "writeOnly", "x-deprecated", "x-sensitive", "xml"])

    static func corrected(
        _ value: IETF.RFC.`8259`.Value,
        by correction: IETF.RFC.`8259`.Value,
        at location: JSON_Schema.Location
    ) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        guard let members = correction.object else { return correction }
        var object = value.object ?? IETF.RFC.`8259`.Object()
        if object["$ref"]?.string != nil, members["$ref"] == nil {
            let given = members.filter { !$0.value.isNull && !besideReference.contains($0.key) }
            if given.count == 1, let nullable = members["nullable"], !nullable.isNull {
                throw .unexpected(nullable, at: location.appending("nullable"))
            }
            if !given.isEmpty { object["$ref"] = .none }
        }
        for member in members {
            if member.value.isNull {
                object[member.key] = .none
            } else {
                object[member.key] = try corrected(object[member.key] ?? .null, by: member.value, at: location.appending(member.key))
            }
        }
        return .object(object)
    }
}
