import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Record Tests` {}

extension `OpenAPI.Generator.Record Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    static func output(
        states: String = #"["open", "paid"]"#,
        keeping record: OpenAPI.Generator.Record = .init()
    ) throws -> OpenAPI.Generator.Output {
        try output(of: #"{"type": "string", "enum": \#(states)}"#, keeping: record)
    }

    static func output(
        of state: String,
        beside schemas: String = "",
        keeping record: OpenAPI.Generator.Record = .init()
    ) throws -> OpenAPI.Generator.Output {
        try Shop.output(
            paths: ##"{"/orders/{order_id}": {"get": \##(Shop.operation(reply: ##"{"$ref": "#/components/schemas/order"}"##))}}"##,
            schemas: #"{\#(schemas)"order": {"type": "object", "properties": {"state": \#(state)}}}"#,
            record: record
        )
    }

    static func union(_ members: String...) -> String { #"{"anyOf": [\#(members.joined(separator: ", "))]}"# }

    static let texts = #"{"type": "array", "items": {"type": "string"}}"#

    static let numbers = #"{"type": "array", "items": {"type": "number"}}"#
}

extension `OpenAPI.Generator.Record Tests` {

    @Test
    func `a record holds the name of every operation, call and type`() throws {
        let expected = OpenAPI.Generator.Record(
            operations: ["GET /orders/{order_id}": "orders.get(orderId:)"],
            calls: ["GET /orders/{order_id}": "order(_:).get"],
            types: ["order": "Order"],
            nested: ["Shop.Order.State"],
            cases: ["Shop.Order.State": ["open": "open", "paid": "paid"]]
        )
        #expect(try Self.output().record == expected)
    }

    @Test
    func `a record that is written reads back the same`() throws {
        let record = try Self.output().record
        #expect(try OpenAPI.Generator.Record(record.value) == record)
    }

    @Test
    func `a new name is no change, and each name that changes or vanishes is named`() {
        let earlier = OpenAPI.Generator.Record(
            operations: ["GET /a": "a.get()", "GET /b": "b.get()"],
            calls: ["GET /a": "a.get"],
            types: ["a": "A"],
            nested: ["Shop.A.State", "Shop.A.Kind"]
        )
        let now = OpenAPI.Generator.Record(
            operations: ["GET /a": "a.list()", "GET /c": "c.get()"],
            calls: ["GET /a": "a.get", "GET /c": "c.get"],
            types: ["a": "AValue", "c": "C"],
            nested: ["Shop.A.State", "Shop.C.State"]
        )
        #expect(
            now.changes(since: earlier).map(\.description) == [
                "GET /a: a.get() would become a.list()",
                "GET /b: b.get() would vanish",
                "a: A would become AValue",
                "Shop.A.Kind would vanish",
            ]
        )
        #expect(now.changes(since: now).isEmpty)
    }

    @Test
    func `a list of values that shrinks to one takes its type away`() throws {
        let changes = try Self.output(states: #"["open"]"#).record.changes(since: try Self.output().record)
        #expect(changes.map(\.description) == ["Shop.Order.State would vanish"])
    }
}

extension `OpenAPI.Generator.Record Tests` {

    @Test
    func `a recorded case stays, and one that is new takes another name`() throws {
        let earlier = try Self.output(of: Self.union(#"{"type": "integer"}"#, Self.numbers)).record
        #expect(earlier.cases["Shop.Order.State"] == ["integer": "integer", "number[]": "list"])

        let state = Self.union(#"{"type": "integer"}"#, Self.texts, Self.numbers)
        let now = try Self.output(of: state, keeping: earlier).record
        #expect(now.cases["Shop.Order.State"] == ["integer": "integer", "string[]": "textList", "number[]": "list"])
        #expect(now.changes(since: earlier).isEmpty)

        let fresh = try Self.output(of: state).record
        #expect(fresh.changes(since: earlier).map(\.description) == ["Shop.Order.State number[]: list would become numberList"])
    }

    @Test
    func `a recorded value keeps its case when a new one would take it`() throws {
        let earlier = try Self.output(states: #"["PAID", "open"]"#).record
        let output = try Self.output(states: #"["paid", "PAID", "open"]"#, keeping: earlier)
        #expect(output.record.cases["Shop.Order.State"] == ["paid": "paidValue", "PAID": "paid", "open": "open"])
        #expect(output.record.changes(since: earlier).isEmpty)
    }

    @Test
    func `the case for values the vendor adds keeps its name when the vendor adds the value other`() throws {
        let earlier = try Self.output().record
        let output = try Self.output(states: #"["open", "paid", "other"]"#, keeping: earlier)
        #expect(output.record.cases["Shop.Order.State"]?["other"] == "otherValue")
        #expect(output.types["Types.Order"]?.contains("        case other(String)\n") == true)
        #expect(output.record.changes(since: earlier).isEmpty)
    }

    @Test
    func `a case the vendor takes away cannot stay, and is named`() throws {
        let earlier = try Self.output(states: #"["open", "in_transit", "paid"]"#).record
        let now = try Self.output(keeping: earlier).record
        #expect(now.changes(since: earlier).map(\.description) == ["Shop.Order.State in_transit: inTransit would vanish"])
    }

    @Test
    func `the cases of a union that becomes one object are named, those of a type that vanishes are not`() throws {
        let choice = Self.union(#"{"type": "integer"}"#, #"{"type": "string"}"#)
        let paths = ##"{"/orders": {"get": \##(Shop.operation(reply: ##"{"$ref": "#/components/schemas/order"}"##))}}"##
        let earlier = try Shop.output(paths: paths, schemas: #"{"order": \#(choice)}"#).record
        let schemas = #"{"order": {"type": "object", "properties": {"id": {"type": "string"}}}}"#
        let now = try Shop.output(paths: paths, schemas: schemas, record: earlier).record
        #expect(now.changes(since: earlier).map(\.description) == ["Shop.Order integer: integer would vanish", "Shop.Order string: text would vanish"])
        let gone = try Self.output(of: #"{"type": "string"}"#, keeping: try Self.output().record).record
        #expect(gone.changes(since: try Self.output().record).map(\.description) == ["Shop.Order.State would vanish"])
    }

    @Test
    func `a record without cases takes the present ones`() throws {
        var earlier = try Self.output().record
        earlier.cases = [:]
        let now = try Self.output(states: #"["open"]"#).record
        #expect(now.cases.isEmpty)
        #expect(try Self.output(keeping: earlier).record.cases["Shop.Order.State"] == ["open": "open", "paid": "paid"])
        #expect(try Self.output(keeping: earlier).record.changes(since: earlier).isEmpty)
    }

    @Test
    func `a recorded type keeps its name when a new schema would take it`() throws {
        let earlier = OpenAPI.Generator.Record(types: ["order": "Order"])
        let output = try Self.output(of: ##"{"$ref": "#/components/schemas/Order"}"##, beside: #""Order": {"type": "object", "properties": {"a": {"type": "string"}}}, "#, keeping: earlier)
        #expect(output.record.types == ["order": "Order", "Order": "OrderValue"])
    }
}
