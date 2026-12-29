import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Types.Held Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    private static func gaps(_ schema: String, item: String = "{}") throws -> [String] {
        try Shop.output(paths: #"{"/item": {"get": \#(Shop.operation(reply: schema))}}"#, schemas: #"{"Item": \#(item)}"#).gaps.map(\.description)
    }
}

extension `OpenAPI.Generator.Types.Held Tests` {

    @Test
    func `what a text says of members, items and other keys is named by its place`() throws {
        let labels = """
            {"type": "string", "properties": {"x": {"type": "object", "properties": {"y": {"type": "string"}}}},
             "items": {"type": "object", "properties": {"i": {"type": "string"}}},
             "additionalProperties": {"type": "object", "properties": {"m": {"type": "string"}}}}
            """
        #expect(
            try Self.gaps(#"{"type": "object", "properties": {"labels": \#(labels), "id": {"type": "string"}}}"#) == [
                "property without a type: GET /item reply.labels.x",
                "property without a type: GET /item reply.labels[].i",
                "property without a type: GET /item reply.labels{}.m",
            ]
        )
    }

    @Test
    func `an object that holds itself is looked at once, and what is nearer to the call comes first`() throws {
        let held = { (word: String) in #"{"type": "string", "properties": {"\#(word)": {"type": "string"}}}"# }
        let first = #"{"type": "object", "properties": {"a": {"type": "object", "additionalProperties": {"type": "object", "properties": {"s": \#(held("q"))}}}}}"#
        let item = ##"{"type": "object", "properties": {"self": {"$ref": "#/components/schemas/Item"}, "s": \##(held("w"))}}"##
        #expect(
            try Self.gaps(##"{"allOf": [\##(first), {"$ref": "#/components/schemas/Item"}]}"##, item: item) == [
                "property without a type: GET /item reply.s.w",
                "property without a type: GET /item reply.a{}.s.q",
            ]
        )
    }
}
