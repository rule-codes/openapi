import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Case Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    private static func text(_ values: String) throws -> String {
        let output = try Shop.output(
            paths: ##"""
                {"/items": {"get": {"responses": {"200": {"description": "", "content": {"application/json": {
                    "schema": {"$ref": "#/components/schemas/Item"}}}}}}}}
                """##,
            schemas: #"{"Item": {"type": "object", "properties": {"state": {"type": "string", "enum": [\#(values)]}}}}"#
        )
        return output.types.map(\.element).joined()
    }

    @Test(arguments: [
        ("PENDING", "pending"), ("SUCCEEDED", "succeeded"), ("IN_PROGRESS", "inProgress"),
        ("HTTPServer", "httpServer"), ("IDs", "ids"), ("US_EAST_1", "usEast1"), ("SHA256", "sha256"), ("BITSNL2A", "bitsnl2a"), ("v2Id", "v2Id"), ("GMT+1", "gmtPlusOne"), ("inTransit", "inTransit"),
        ("us-east-1", "usEast1"), ("-1", "minusOne"),
    ])
    func `a word in capitals is one word of a case`(value: String, name: String) throws {
        let text = try Self.text(#""\#(value)", "other_value""#)
        #expect(text.contains("case \(name)\n"))
        #expect(text.contains(#"case "\#(value)": .\#(name)"# + "\n"))
        #expect(text.contains(#"case .\#(name): "\#(value)""# + "\n"))
    }

    @Test
    func `words that would give one case stay apart, and the one spelled so keeps the name`() throws {
        let text = try Self.text(#""PENDING", "pending""#)
        #expect(text.contains(#"case "PENDING": .pending2"# + "\n"))
        #expect(text.contains(#"case "pending": .pending"# + "\n"))
    }

    @Test
    func `words that gave one case before the capitals were joined stay a text`() throws {
        #expect(try Self.text(#""a-b", "a_b""#).contains("public var state: String?\n"))
    }
}
