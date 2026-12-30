extension OpenAPI.Generator {

    struct Directions {

        private var schemas: IETF.RFC.`8259`.Object

        private var copies: [String: String] = [:]

        private init(_ schemas: IETF.RFC.`8259`.Object) {
            self.schemas = schemas
        }
    }
}

extension OpenAPI.Generator.Directions {

    typealias Value = IETF.RFC.`8259`.Value

    private enum Side: String {
        case sent = "readOnly"
        case answered = "writeOnly"
    }

    private static let component = "#/components/schemas/"

    private static let plain: Set<String> = ["const", "default", "enum", "example", "examples", "extensions", "required", "type"]

    private static let maps: Set<String> = ["$defs", "dependentSchemas", "patternProperties", "properties"]

    static func split(_ value: Value) -> Value {
        guard var document = value.object, var components = document["components"]?.object, let schemas = components["schemas"]?.object,
            let paths = document["paths"]
        else { return value }
        var directions = Self(schemas)
        let bodies = [components["requestBodies"], paths].compactMap(\.self)
        let sent = directions.reached(from: bodies.flatMap { Self.schemas(in: $0, below: "requestBody", isBelow: $0 != paths) }, on: .sent)
        let rest = components.filter { $0.key != "schemas" && $0.key != "requestBodies" }.map(\.value) + [paths]
        let answered = directions.reached(from: rest.flatMap { Self.schemas(in: $0, except: "requestBody") }, on: .answered)
        let changed = directions.changed(among: sent)
        for name in schemas.map(\.key) where changed.contains(name) && answered.contains(name) {
            directions.copies[name] = directions.free(name)
        }
        for name in schemas.map(\.key) {
            guard let schema = schemas[name] else { continue }
            if let copy = directions.copies[name] {
                directions.schemas[copy] = directions.written(schema, on: .sent)
                directions.schemas[name] = directions.written(schema, on: .answered)
            } else if changed.contains(name) {
                directions.schemas[name] = directions.written(schema, on: .sent)
            } else if answered.contains(name), !sent.contains(name) {
                directions.schemas[name] = directions.written(schema, on: .answered)
            }
        }
        if let held = components["requestBodies"] { components["requestBodies"] = directions.body(held) }
        if let held = components["responses"] { components["responses"] = directions.coded(held, on: .answered) }
        components["schemas"] = .object(directions.schemas)
        document["components"] = .object(components)
        document["paths"] = directions.placed(paths)
        return .object(document)
    }

    private func free(_ name: String) -> String {
        let taken = Set(schemas.map(\.key)).union(copies.values)
        var copy = name + "Request"
        var number = 2
        while taken.contains(copy) {
            copy = "\(name)Request\(number)"
            number += 1
        }
        return copy
    }

    private static func schemas(in value: Value, below word: String, isBelow: Bool = false) -> [Value] {
        if let array = value.array { return array.flatMap { schemas(in: $0, below: word, isBelow: isBelow) } }
        guard let object = value.object else { return [] }
        return object.flatMap { member in
            isBelow && member.key == "schema" ? [member.value] : schemas(in: member.value, below: word, isBelow: isBelow || member.key == word)
        }
    }

    private static func schemas(in value: Value, except word: String) -> [Value] {
        if let array = value.array { return array.flatMap { schemas(in: $0, except: word) } }
        guard let object = value.object else { return [] }
        return object.flatMap { member in
            member.key == "schema" ? [member.value] : member.key == word ? [] : schemas(in: member.value, except: word)
        }
    }

    private func reached(from roots: [Value], on side: Side) -> Set<String> {
        var reached: Set<String> = []
        var waiting = roots
        while let schema = waiting.popLast() {
            for name in Self.names(in: schema, on: side) where reached.insert(name).inserted {
                if let held = schemas[name] { waiting.append(held) }
            }
        }
        return reached
    }

    private func changed(among names: Set<String>) -> Set<String> {
        var users: [String: [String]] = [:]
        var changed: Set<String> = []
        var waiting: [String] = []
        for name in names {
            guard let schema = schemas[name] else { continue }
            for used in Self.names(in: schema, on: .sent) { users[used, default: []].append(name) }
            if Self.hasDirection(schema), changed.insert(name).inserted { waiting.append(name) }
        }
        while let name = waiting.popLast() {
            for user in users[name] ?? [] where changed.insert(user).inserted { waiting.append(user) }
        }
        return changed
    }

    private static func isLeft(_ schema: Value, on side: Side) -> Bool { schema[side.rawValue]?.bool != true }

    private static func hasDirection(_ schema: Value) -> Bool {
        below(schema, on: nil).contains { !isLeft($0, on: .sent) || !isLeft($0, on: .answered) || hasDirection($0) }
    }

    private static func names(in schema: Value, on side: Side) -> [String] {
        let own = [schema["$ref"]].compactMap(\.self) + (schema["discriminator"]?["mapping"]?.object?.map(\.value) ?? [])
        return own.compactMap { $0.string.flatMap(name) } + below(schema, on: side).flatMap { names(in: $0, on: side) }
    }

    private static func name(_ reference: String) -> String? {
        reference.hasPrefix(component) ? String(reference.dropFirst(component.count)) : nil
    }

    private static func below(_ schema: Value, on side: Side?) -> [Value] {
        guard let object = schema.object else { return [] }
        return object.flatMap { member -> [Value] in
            if plain.contains(member.key) || member.key == "discriminator" { return [] }
            if maps.contains(member.key), let held = member.value.object {
                return held.map(\.value).filter { value in side.map { isLeft(value, on: $0) } ?? true }
            }
            return member.value.array.map(Swift.Array.init) ?? [member.value]
        }
    }

    private func written(_ schema: Value, on side: Side) -> Value {
        guard var object = schema.object else { return schema }
        var left: Set<String> = []
        for member in object {
            switch member.key {
            case "$ref": object[member.key] = reference(member.value, on: side)

            case "discriminator":
                guard var stated = member.value.object, var mapping = stated["mapping"]?.object else { continue }
                for target in mapping { mapping[target.key] = reference(target.value, on: side) }
                stated["mapping"] = .object(mapping)
                object[member.key] = .object(stated)

            case let key where Self.plain.contains(key): continue

            case let key where Self.maps.contains(key):
                guard var held = member.value.object else { continue }
                for entry in held {
                    let isLeft = Self.isLeft(entry.value, on: side)
                    held[entry.key] = isLeft ? written(entry.value, on: side) : .none
                    if !isLeft { left.insert(entry.key) }
                }
                object[key] = .object(held)

            default:
                guard let array = member.value.array else {
                    object[member.key] = written(member.value, on: side)
                    continue
                }
                var elements = IETF.RFC.`8259`.Array()
                for element in array { elements.append(written(element, on: side)) }
                object[member.key] = .array(elements)
            }
        }
        if !left.isEmpty, let required = object["required"]?.array {
            var kept = IETF.RFC.`8259`.Array()
            for name in required where name.string.map(left.contains) != true { kept.append(name) }
            object["required"] = kept.isEmpty ? .none : .array(kept)
        }
        return .object(object)
    }

    private func reference(_ value: Value, on side: Side) -> Value {
        guard side == .sent, let copy = value.string.flatMap(Self.name).flatMap({ copies[$0] }) else { return value }
        return .string(Self.component + copy)
    }

    private func placed(_ value: Value) -> Value {
        guard var paths = value.object else { return value }
        for path in paths {
            guard var item = path.value.object else { continue }
            for method in item {
                guard var operation = method.value.object else { continue }
                if let held = operation["requestBody"] { operation["requestBody"] = body(held) }
                if let held = operation["responses"] { operation["responses"] = coded(held, on: .answered) }
                item[method.key] = .object(operation)
            }
            paths[path.key] = .object(item)
        }
        return .object(paths)
    }

    private func body(_ value: Value) -> Value { coded(value, on: .sent) }

    private func coded(_ value: Value, on side: Side) -> Value {
        if let array = value.array {
            var elements = IETF.RFC.`8259`.Array()
            for element in array { elements.append(coded(element, on: side)) }
            return .array(elements)
        }
        guard var object = value.object else { return value }
        for member in object { object[member.key] = member.key == "schema" ? written(member.value, on: side) : coded(member.value, on: side) }
        return .object(object)
    }
}
