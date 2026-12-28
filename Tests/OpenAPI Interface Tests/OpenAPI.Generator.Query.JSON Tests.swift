import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Query.JSON Tests` {}

extension `OpenAPI.Generator.Query.JSON Tests` {

    static func output(method: String = "get") throws -> OpenAPI.Generator.Output {
        let filter = #"{"name": "filter", "in": "query", "content": {"application/json": {"schema": {"type": "object", "properties": {"state": {"type": "string", "enum": ["open", "done"]}}}}}}"#
        let fields = #"{"name": "fields", "in": "query", "required": true, "content": {"application/json": {"schema": {"type": "array", "minItems": 2, "items": {"type": "string"}}}}}"#
        let note = #"{"name": "note", "in": "query", "content": {"text/plain": {"schema": {"type": "string"}}}}"#
        let reply = #""responses": {"200": {"description": "", "content": {"application/json": {"schema": {"type": "object"}}}}}"#
        return try `OpenAPI Interface Tests`.output(
            paths: #"{"/orders": {"\#(method)": {"parameters": [\#(filter), \#(fields), \#(note)], \#(reply)}}}"#,
            schemas: "{}",
            profile: .init(namespace: "Shop")
        )
    }
}

extension `OpenAPI.Generator.Query.JSON Tests` {

    @Test
    func `a query parameter whose content is JSON is a JSON text of the type its schema names`() throws {
        let output = try Self.output()
        let text = output.contracts.map(\.element).joined()

        #expect(text.contains("        public var fields: JSON.Text<[String]>\n"))
        #expect(text.contains(".Filter>?\n"))
        #expect(text.contains("        public var filter: JSON.Text<Shop."))
        #expect(text.contains("        public var note: String?\n"))
        #expect(text.contains("case open"))
        #expect(OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element)).isComplete)
    }

    @Test
    func `a list in JSON that is shorter than stated is refused before it is sent`() throws {
        let text = try Self.output().contracts.map(\.element).joined()

        #expect(text.contains(#".minimum(2, "fields") { $0.fields.value.count }"#))
    }

    @Test
    func `the module that makes a JSON text is exported`() throws {
        let modules = try Self.output().modules()

        #expect(modules.last?.files["Exports"]?.contains("@_exported public import Form_JSON\n") == true)
    }
}
