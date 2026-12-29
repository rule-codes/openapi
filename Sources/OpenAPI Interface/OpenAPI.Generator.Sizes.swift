extension OpenAPI.Generator {

    struct Sizes {

        // TRACKING: rule-codes/toolchain-issues#187. Swift 6.4.x takes minutes and gigabytes to compile a copy of a value
        // that stores thousands of words inline, so a property that stores more words than this holds them in a box.
        private static let limit: UInt = 256

        private var known: [String: UInt] = [:]
    }
}

extension OpenAPI.Generator.Sizes {

    mutating func exceeds(
        _ schema: JSON_Schema,
        in owner: String?,
        _ loops: inout OpenAPI.Generator.Loops,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> Bool {
        try size(schema, in: owner, &loops, &schemas) > Self.limit
    }

    mutating func isLarge(
        _ shape: OpenAPI.Generator.Shape,
        in owner: String?,
        _ loops: inout OpenAPI.Generator.Loops,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> Bool {
        try size(shape, in: owner, &loops, &schemas) > Self.frame
    }

    private mutating func size(
        _ schema: JSON_Schema,
        in owner: String?,
        _ loops: inout OpenAPI.Generator.Loops,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> UInt {
        let shape = try schemas.shape(schema)
        guard !shape.properties.isEmpty else {
            let members = try schemas.alternatives(shape).members
            guard members.count == 1, try schemas.tags(members) == nil else { return Self.word(shape, isChoice: !members.isEmpty) }
            return try size(members[0], in: owner, &loops, &schemas)
        }
        guard let name = OpenAPI.Generator.Schemas.component(schema) else { return try size(shape, in: owner, &loops, &schemas) }
        if let size = known[name] { return size }
        let size = try size(shape, in: name, &loops, &schemas)
        known[name] = size
        return size
    }

    private mutating func size(
        _ shape: OpenAPI.Generator.Shape,
        in owner: String?,
        _ loops: inout OpenAPI.Generator.Loops,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> UInt {
        var total: UInt = 0
        for (_, property) in shape.properties {
            guard total <= Self.limit else { return total }
            if let owner, try loops.closes(property, in: owner, &schemas) {
                total += 1
            } else {
                let size = try size(property, in: owner, &loops, &schemas)
                total += size > Self.limit ? 1 : size
            }
        }
        return total
    }

    private static func word(_ shape: OpenAPI.Generator.Shape, isChoice: Bool) -> UInt {
        isChoice || shape.kind == .string ? 2 : 1
    }
}

extension OpenAPI.Generator.Sizes {

    private static let frame: UInt = 64
}
