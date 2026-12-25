extension OpenAPI.Generator {

    struct Schemas {

        let document: OpenAPI.Document

        private var shapes: [IETF.RFC.`3986`.URI: Shape] = [:]

        init(_ document: OpenAPI.Document) {
            self.document = document
        }
    }
}

extension OpenAPI.Generator.Schemas {

    static func reference(_ schema: JSON_Schema) -> IETF.RFC.`3986`.URI? {
        guard case .object(let object) = schema else { return nil }
        for case .ref(let target) in object.keywords { return target }
        return nil
    }

    private static func parts(_ schema: JSON_Schema) -> [JSON_Schema]? {
        guard case .object(let object) = schema else { return nil }
        for case .allOf(let parts) in object.keywords { return parts }
        return nil
    }

    func resolved(_ schema: JSON_Schema) throws(OpenAPI.Error) -> JSON_Schema {
        var schema = schema
        var visited: Set<IETF.RFC.`3986`.URI> = []
        while let target = Self.reference(schema) {
            guard visited.insert(target).inserted else { throw .unresolved(target) }
            schema = try document.schema(target)
        }
        return schema
    }

    mutating func shape(_ schema: JSON_Schema) throws(OpenAPI.Error) -> OpenAPI.Generator.Shape {
        if let target = Self.reference(schema) {
            if let shape = shapes[target] { return shape }
            let shape = try shape(try resolved(schema))
            shapes[target] = shape
            return shape
        }
        var shape = OpenAPI.Generator.Shape(schema)
        guard let parts = Self.parts(schema) else { return shape }
        if shape.kinds == nil { shape.kinds = [.object] }
        for part in parts { shape.add(try self.shape(part)) }
        return shape
    }

    mutating func kind(_ schema: JSON_Schema) throws(OpenAPI.Error) -> JSON_Schema.Kind? { try shape(schema).kind }

    mutating func alternatives(
        _ shape: OpenAPI.Generator.Shape
    ) throws(OpenAPI.Error) -> (members: [JSON_Schema], clears: Bool) {
        var members: [JSON_Schema] = []
        var clears = false
        for member in shape.members {
            if OpenAPI.Generator.Shape(member).values == [.string("")] {
                clears = true
            } else if try kind(member) != .null, !Self.constrains(member), !members.contains(member) {
                members.append(member)
            }
        }
        return (members, clears)
    }

    private static func constrains(_ schema: JSON_Schema) -> Bool {
        guard case .object(let object) = schema else { return true }
        return object.keywords.allSatisfy { keyword in
            switch keyword {
            case .required, .not: true
            default: false
            }
        }
    }

    mutating func nullable(_ schema: JSON_Schema) throws(OpenAPI.Error) -> Bool {
        let shape = OpenAPI.Generator.Shape(try resolved(schema))
        if shape.allowsNull { return true }
        for member in shape.members where try kind(member) == .null { return true }
        return false
    }

    mutating func constants(
        _ schema: JSON_Schema
    ) throws(OpenAPI.Error) -> OpenAPI.Map<IETF.RFC.`8259`.Value> {
        var constants: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]
        for (name, property) in try shape(schema).properties {
            guard let values = OpenAPI.Generator.Shape(try resolved(property)).values, values.count == 1 else { continue }
            if values[0].string != nil || values[0].bool != nil { constants[name] = values[0] }
        }
        return constants
    }

    mutating func tags(_ members: [JSON_Schema]) throws(OpenAPI.Error) -> OpenAPI.Map<JSON_Schema>? {
        var tags: OpenAPI.Map<JSON_Schema> = [:]
        for member in members {
            guard Self.reference(member) == nil else { return nil }
            let shape = try shape(member)
            guard shape.properties.count == 1, let (name, schema) = shape.properties.first(where: { _ in true }),
                shape.required == [name], shape.additional == .boolean(false), tags[name] == nil
            else { return nil }
            tags[name] = schema
        }
        return tags.isEmpty ? nil : tags
    }

    mutating func lists(_ schema: JSON_Schema) throws(OpenAPI.Error) -> Bool {
        if try kind(schema) == .array { return true }
        let properties = try shape(schema).properties
        if let object = properties["object"], OpenAPI.Generator.Shape(try resolved(object)).values == [.string("list")] {
            return true
        }
        guard properties["total_count"] != nil else { return false }
        for (_, property) in properties where try kind(property) == .array { return true }
        return false
    }
}
