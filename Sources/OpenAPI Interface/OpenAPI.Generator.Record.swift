extension OpenAPI.Generator {

    public struct Record: Sendable, Hashable {

        public var operations: OpenAPI.Map<String>

        public var calls: OpenAPI.Map<String>

        public var types: OpenAPI.Map<String>

        public var nested: Set<String>

        public var placeholders: [String]

        public init(
            operations: OpenAPI.Map<String> = [:],
            calls: OpenAPI.Map<String> = [:],
            types: OpenAPI.Map<String> = [:],
            nested: Set<String> = [],
            placeholders: [String] = []
        ) {
            self.operations = operations
            self.calls = calls
            self.types = types
            self.nested = nested
            self.placeholders = placeholders
        }
    }
}

extension OpenAPI.Generator.Record {

    public init(_ value: IETF.RFC.`8259`.Value) throws(OpenAPI.Error) {
        self.init()
        let location = JSON_Schema.Location()
        for (name, member) in try OpenAPI.Map(members: value, at: location) {
            let place = location.appending(name)
            switch name {
            case "operations": operations = try OpenAPI.Map(texts: member, at: place)
            case "calls": calls = try OpenAPI.Map(texts: member, at: place)
            case "types": types = try OpenAPI.Map(texts: member, at: place)
            case "nested": nested = Set(try member.texts(at: place))
            case "placeholders": placeholders = try member.texts(at: place)
            default: throw .unexpected(member, at: place)
            }
        }
    }

    public var value: IETF.RFC.`8259`.Value {
        var object: IETF.RFC.`8259`.Object = .init([
            (key: "operations", value: operations.json),
            (key: "calls", value: calls.json),
            (key: "types", value: types.json),
            (key: "nested", value: .array(IETF.RFC.`8259`.Array(nested.sorted().map { .string($0) }))),
        ])
        if !placeholders.isEmpty {
            object["placeholders"] = .array(IETF.RFC.`8259`.Array(placeholders.map { .string($0) }))
        }
        return .object(object)
    }
}

extension OpenAPI.Generator.Record {

    public func changes(since earlier: Self) -> [Change] {
        var changes = Self.changes(from: earlier.operations, to: operations)
        changes += Self.changes(from: earlier.calls, to: calls)
        changes += Self.changes(from: earlier.types, to: types)
        changes += earlier.nested.subtracting(nested).sorted().map { Change(entry: $0, earlier: $0, now: nil) }
        return changes
    }

    private static func changes(from earlier: OpenAPI.Map<String>, to now: OpenAPI.Map<String>) -> [Change] {
        earlier.compactMap { entry, name in
            now[entry] == name ? nil : Change(entry: entry, earlier: name, now: now[entry])
        }
    }
}
