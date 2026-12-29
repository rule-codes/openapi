extension OpenAPI.Generator {

    struct Schemas {

        private(set) var document: OpenAPI.Document

        var formats: [OpenAPI.Generator.Format]

        private var shapes: [IETF.RFC.`3986`.URI: Shape] = [:]

        private var shaping: Set<IETF.RFC.`3986`.URI> = []

        private var sources: [JSON_Schema: [String: [JSON_Schema]]] = [:]

        init(_ document: OpenAPI.Document, formats: [OpenAPI.Generator.Format] = OpenAPI.Generator.Format.standard) {
            self.document = document
            self.formats = formats
        }
    }
}

extension OpenAPI.Generator.Schemas {

    static func reference(_ schema: JSON_Schema) -> IETF.RFC.`3986`.URI? {
        guard case .object(let object) = schema else { return nil }
        for case .ref(let target) in object.keywords { return target }
        return nil
    }

    static func named(_ name: String) -> JSON_Schema {
        let token = name.substituting("~", with: "~0").substituting("/", with: "~1")
        return .object(JSON_Schema.Object([.ref(IETF.RFC.`3986`.URI(unchecked: "#/components/schemas/\(token)"))]))
    }

    static func component(_ schema: JSON_Schema) -> String? {
        reference(schema).flatMap { OpenAPI.Components.name(of: $0, in: \.schemas) }
    }

    static func extended(_ schema: JSON_Schema) -> [String] { (parts(schema) ?? []).compactMap(component) }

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

    mutating func root(_ schema: JSON_Schema) throws(OpenAPI.Error) -> String? {
        let name = try markup(schema).name
        let shape = try shape(schema)
        guard shape.properties.isEmpty, shape.members.isEmpty, shape.kind != .object, shape.kind != .array else {
            return name ?? Self.component(schema)
        }
        return name
    }

    func isMarkupAlone() throws(OpenAPI.Error) -> Bool {
        var types: Set<String> = []
        for (_, item) in document.paths?.items ?? [:] {
            for method in OpenAPI.Method.allCases {
                guard let operation = item.operations[method] else { continue }
                if let body = operation.body { types.formUnion(try document.resolve(body, in: \.bodies).content.names) }
                let replies = (operation.responses?.statuses ?? [:]).map(\.element) + [operation.responses?.default].compactMap(\.self)
                for reply in replies { types.formUnion(try document.resolve(reply, in: \.responses).content?.names ?? []) }
            }
        }
        return types.contains(where: OpenAPI.Generator.Raw.isXML) && !types.contains { $0.contains("json") }
    }

    func markup(_ schema: JSON_Schema) throws(OpenAPI.Error) -> OpenAPI.Generator.Markup {
        var objects: [IETF.RFC.`8259`.Object] = []
        var visited: Set<IETF.RFC.`3986`.URI> = []
        var next: JSON_Schema? = schema
        while case .object(let object)? = next {
            for case .other("xml", let value) in object.keywords { objects += value.object.map { [$0] } ?? [] }
            next = nil
            guard let target = Self.reference(.object(object)), visited.insert(target).inserted else { continue }
            next = try document.schema(target)
        }
        return OpenAPI.Generator.Markup(objects)
    }

    mutating func shape(_ schema: JSON_Schema) throws(OpenAPI.Error) -> OpenAPI.Generator.Shape {
        if let target = Self.reference(schema) {
            if let shape = shapes[target] { return shape }
            guard shaping.insert(target).inserted else {
                var shape = OpenAPI.Generator.Shape(try resolved(schema))
                shape.formats = formats
                return shape
            }
            defer { shaping.remove(target) }
            let shape = try shape(try resolved(schema))
            shapes[target] = shape
            return shape
        }
        var shape = OpenAPI.Generator.Shape(schema)
        shape.formats = formats
        if let parts = Self.parts(schema) {
            if shape.kinds == nil { shape.kinds = [.object] }
            for part in parts {
                var added = try self.shape(part)
                try join(&added, to: shape)
                shape.add(added)
            }
        }
        try distribute(&shape)
        if let origins = sources[schema] { shape.origins = origins }
        if !shape.properties.isEmpty || shape.groups.count > 1 { try fold(&shape, within: []) }
        return shape
    }

    private mutating func join(_ added: inout OpenAPI.Generator.Shape, to shape: OpenAPI.Generator.Shape) throws(OpenAPI.Error) {
        for (name, held) in shape.properties {
            guard let property = added.properties[name], property != held else { continue }
            let (before, after) = (try self.shape(held), try self.shape(property))
            guard !after.properties.isEmpty, before.properties.contains(where: { after.properties[$0.name] == nil }) else { continue }
            var keywords: [JSON_Schema.Keyword] = [.allOf([held, property])]
            let (heldMayBeNull, propertyMayBeNull) = (try nullable(held), try nullable(property))
            if heldMayBeNull || propertyMayBeNull { keywords.append(.type(.any([.object, .null]))) }
            added.properties[name] = .object(JSON_Schema.Object(keywords))
        }
    }

    private mutating func distribute(_ shape: inout OpenAPI.Generator.Shape) throws(OpenAPI.Error) {
        guard shape.groups.count == 1, let group = shape.groups.first, group.count > 1, !shape.properties.isEmpty else { return }
        var variants: [OpenAPI.Generator.Shape] = []
        for member in group {
            let variant = try self.shape(member)
            guard !variant.properties.isEmpty else { return }
            variants.append(variant)
        }
        guard let first = variants.first, try isDiscriminated(variants, by: first.properties.names), try refines(variants, shape.properties) else { return }
        var members: [JSON_Schema] = []
        members.reserveCapacity(variants.count)
        for variant in variants {
            var properties = shape.properties
            for (name, property) in variant.properties { properties[name] = property }
            var required = shape.required
            required += variant.required.filter { !required.contains($0) }
            var keywords: [JSON_Schema.Keyword] = [
                .type(.one(.object)),
                .properties(properties.map { JSON_Schema.Member(name: $0.name, schema: $0.element) }),
            ]
            if !required.isEmpty { keywords.append(.required(required)) }
            let member = JSON_Schema.object(JSON_Schema.Object(keywords))
            var origins = shape.origins
            for (name, schemas) in variant.origins { origins[name, default: []] += schemas }
            sources[member] = origins
            members.append(member)
        }
        shape.properties = [:]
        shape.required = []
        shape.origins = [:]
        shape.any = nil
        shape.others = []
        shape.one = members
    }

    private mutating func isDiscriminated(_ variants: [OpenAPI.Generator.Shape], by names: [String]) throws(OpenAPI.Error) -> Bool {
        for name in names {
            var seen: [IETF.RFC.`8259`.Value] = []
            for variant in variants {
                guard let property = variant.properties[name], let values = try shape(property).values, values.count == 1, !seen.contains(values[0])
                else { break }
                seen.append(values[0])
            }
            if seen.count == variants.count { return true }
        }
        return false
    }

    private mutating func refines(
        _ variants: [OpenAPI.Generator.Shape],
        _ properties: OpenAPI.Map<JSON_Schema>
    ) throws(OpenAPI.Error) -> Bool {
        for (name, held) in properties {
            guard try isFree(held) else { continue }
            for variant in variants {
                if let property = variant.properties[name], try !isFree(property) { return true }
            }
        }
        return false
    }

    private mutating func isFree(_ schema: JSON_Schema) throws(OpenAPI.Error) -> Bool {
        let shape = try shape(schema)
        return shape.kind == .object && shape.properties.isEmpty && shape.members.isEmpty
    }

    private mutating func fold(
        _ shape: inout OpenAPI.Generator.Shape,
        within seen: Set<IETF.RFC.`3986`.URI>
    ) throws(OpenAPI.Error) {
        for group in shape.groups {
            var objects: [OpenAPI.Generator.Shape] = []
            for member in group {
                var seen = seen
                if let target = Self.reference(member), !seen.insert(target).inserted { continue }
                var object = try self.shape(member)
                if object.properties.isEmpty { try fold(&object, within: seen) }
                if !object.properties.isEmpty { objects.append(object) }
            }
            var added: OpenAPI.Map<JSON_Schema> = [:]
            var nullable: Set<String> = []
            for object in objects {
                for (name, schemas) in object.origins { shape.origins[name, default: []] += schemas }
                for (name, property) in object.properties {
                    if try self.nullable(property) { nullable.insert(name) }
                    guard shape.properties[name] == nil else { continue }
                    if let held = added[name] {
                        added[name] = try merged(held, property)
                    } else {
                        added[name] = property
                    }
                }
            }
            for (name, property) in added {
                shape.properties[name] = property
                if !nullable.contains(name), objects.allSatisfy({ $0.required.contains(name) }) {
                    shape.required.append(name)
                } else {
                    shape.varying.insert(name)
                }
            }
        }
    }

    private mutating func merged(_ one: JSON_Schema, _ other: JSON_Schema) throws(OpenAPI.Error) -> JSON_Schema {
        guard one != other else { return one }
        let (first, second) = (try shape(one), try shape(other))
        switch (first.kind, second.kind) {
        case (.string, .string) where first.stated == second.stated:
            if first.stated != nil { return one }
            guard let values = first.values, let more = second.values else {
                return .object(JSON_Schema.Object([.type(.one(.string))]))
            }
            let all = values + more.filter { !values.contains($0) }
            return .object(JSON_Schema.Object([.type(.one(.string)), .enum(all)]))

        case (.integer, .integer), (.number, .number), (.boolean, .boolean):
            return one

        default:
            guard case .object(let object) = one, object.keywords.count == 1, case .anyOf(let members) = object.keywords[0]
            else { return .object(JSON_Schema.Object([.anyOf([one, other])])) }
            return members.contains(other) ? one : .object(JSON_Schema.Object([.anyOf(members + [other])]))
        }
    }

    mutating func kind(_ schema: JSON_Schema) throws(OpenAPI.Error) -> JSON_Schema.Kind? { try shape(schema).kind }

    mutating func isObject(_ schema: JSON_Schema) throws(OpenAPI.Error) -> Bool {
        let shape = try shape(schema)
        guard shape.members.isEmpty else {
            var objects = 0
            for member in shape.members {
                let kind = try kind(member)
                guard kind == .object || kind == .null else { return false }
                if kind == .object { objects += 1 }
            }
            return objects > 0
        }
        return shape.kind == .object
    }

    mutating func minimumItems(_ schema: JSON_Schema) throws(OpenAPI.Error) -> Int? {
        let shape = try shape(schema)
        if let least = shape.minimumItems { return least }
        for member in shape.members {
            if let least = try self.shape(member).minimumItems { return least }
        }
        return nil
    }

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
        if members.count == 2, let bytes = try encoded(members) { members = [bytes] }
        return (members, clears)
    }

    private mutating func encoded(_ members: [JSON_Schema]) throws(OpenAPI.Error) -> JSON_Schema? {
        var encoded: JSON_Schema?
        var isBinary = false
        for member in members {
            let shape = try shape(member)
            guard shape.kind == .string else { return nil }
            switch shape.stated {
            case .byte?, .base64url?, .base64urlUnpadded?: encoded = member
            default: isBinary = isBinary || shape.format == "binary"
            }
        }
        return isBinary ? encoded : nil
    }

    mutating func isEitherBytes(_ schema: JSON_Schema) throws(OpenAPI.Error) -> Bool {
        let members = try shape(schema).members
        guard members.count == 2 else { return false }
        return try encoded(members) != nil
    }

    mutating func present(_ schema: JSON_Schema) throws(OpenAPI.Error) -> JSON_Schema {
        let shape = try shape(schema)
        guard !shape.members.isEmpty else { return schema }
        let members = try alternatives(shape).members
        guard members.count == 1, let member = members.first else { return schema }
        return member
    }

    mutating func isFile(_ schema: JSON_Schema) throws(OpenAPI.Error) -> Bool {
        if try shape(present(schema)).format == "binary" { return true }
        return try isEitherBytes(schema)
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
        let resolved = try resolved(schema)
        let shape = OpenAPI.Generator.Shape(resolved)
        if shape.allowsNull { return true }
        for member in shape.members where try kind(member) == .null { return true }
        if let parts = Self.parts(resolved), parts.count == 1 { return try nullable(parts[0]) }
        return false
    }

    func isSensitive(_ schema: JSON_Schema) throws(OpenAPI.Error) -> Bool {
        var visited: Set<IETF.RFC.`3986`.URI> = []
        var waiting = [schema]
        while let next = waiting.popLast() {
            let shape = OpenAPI.Generator.Shape(next)
            if shape.isSensitive { return true }
            waiting += (Self.parts(next) ?? []) + shape.members + [shape.items, shape.additional].compactMap(\.self)
            if let target = Self.reference(next), visited.insert(target).inserted { waiting.append(try document.schema(target)) }
        }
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

    mutating func isRemainder(_ schema: JSON_Schema) throws(OpenAPI.Error) -> Bool {
        let shape = try shape(schema)
        guard shape.properties.count == 1, let (_, property) = shape.properties.first(where: { _ in true }),
            case .object(let object) = property
        else { return false }
        return object.keywords.contains { keyword in
            guard case .not(let excluded) = keyword else { return false }
            return OpenAPI.Generator.Shape(excluded).values?.isEmpty == false
        }
    }

    mutating func fixed(
        _ name: String,
        of shape: OpenAPI.Generator.Shape
    ) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value? {
        guard !shape.varying.contains(name), let property = shape.properties[name], !(try nullable(property)) else { return nil }
        let held = try self.shape(property)
        guard let values = held.values, values.count == 1, held.stated == nil else { return nil }
        let value = values[0]
        guard value.string?.isEmpty == false || value.bool != nil else { return nil }
        if shape.required.contains(name) { return value }
        guard try standard(property) == value else { return nil }
        return value
    }

    func standard(_ schema: JSON_Schema) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value? {
        for case .object(let object) in [schema, try resolved(schema)] {
            for case .default(let value) in object.keywords { return value }
        }
        return nil
    }

    mutating func add(_ schema: JSON_Schema, named name: String) {
        var components = document.components ?? OpenAPI.Components()
        components.schemas = components.schemas ?? [:]
        components.schemas?[name] = schema
        document.components = components
    }

    mutating func isPlain(_ members: [JSON_Schema]) throws(OpenAPI.Error) -> Bool {
        for member in members {
            switch try kind(member) {
            case .string?, .integer?, .number?, .boolean?: continue
            case .object?, .array?, .null?, nil: return false
            }
        }
        return !members.isEmpty
    }

    mutating func isFlag(_ schema: JSON_Schema) throws(OpenAPI.Error) -> Bool {
        let shape = try shape(schema)
        if shape.kind == .boolean { return true }
        let members = try alternatives(shape).members
        for member in members where try kind(member) != .boolean { return false }
        return !members.isEmpty
    }

    mutating func isPart(_ schema: JSON_Schema) throws(OpenAPI.Error) -> Bool {
        let shape = try shape(schema)
        return shape.kind != nil && shape.kind != .string || !shape.members.isEmpty
    }

    mutating func isEvent(_ schema: JSON_Schema) throws(OpenAPI.Error) -> Bool {
        let shape = try shape(schema)
        guard shape.properties.isEmpty else { return shape.required.contains("event") && shape.required.contains("data") }
        let members = try alternatives(shape).members
        for member in members where try !isEvent(member) { return false }
        return !members.isEmpty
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

    private static let paging: Set<String> = [
        "count", "cursor", "hasmore", "next", "nextcursor", "nextpage", "nextpagetoken", "pagetoken", "pagination", "paging", "total",
        "totalcount",
    ]

    mutating func wraps(_ schema: JSON_Schema) throws(OpenAPI.Error) -> Bool {
        var arrays = 0
        var isPaged = false
        for (name, property) in try shape(schema).properties {
            if try kind(property) == .array {
                arrays += 1
            } else if Self.paging.contains(name.lowercased().filter { $0 != "_" && $0 != "-" }) {
                isPaged = true
            }
        }
        return arrays == 1 && isPaged
    }
}
