import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Record Tests` {}

extension `OpenAPI.Generator.Record Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    static func output(states: String = #"["open", "paid"]"#) throws -> OpenAPI.Generator.Output {
        try Shop.output(
            paths: ##"{"/orders/{order_id}": {"get": \##(Shop.operation(reply: ##"{"$ref": "#/components/schemas/order"}"##))}}"##,
            schemas: #"{"order": {"type": "object", "properties": {"state": {"type": "string", "enum": \#(states)}}}}"#
        )
    }
}

extension `OpenAPI.Generator.Record Tests` {

    @Test
    func `a record holds the name of every operation, call and type`() throws {
        let expected = OpenAPI.Generator.Record(
            operations: ["GET /orders/{order_id}": "orders.get(orderId:)"],
            calls: ["GET /orders/{order_id}": "order(_:).get"],
            types: ["order": "Order"],
            nested: ["Shop.Order.State"]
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
