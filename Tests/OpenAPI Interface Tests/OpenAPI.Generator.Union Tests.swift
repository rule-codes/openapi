import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Union Tests` {}

extension `OpenAPI.Generator.Union Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    static let file = #"{"anyOf": [{"type": "string", "format": "binary"}, {"type": "string", "format": "byte"}]}"#

    static func output(_ content: String) throws -> OpenAPI.Generator.Output {
        try Shop.output(paths: #"{"/media": {"post": {"requestBody": {"content": \#(content)}, "responses": {}}}}"#)
    }
}

extension `OpenAPI.Generator.Union Tests` {

    @Test
    func `bytes go as a file part where the description offers a multipart body`() throws {
        let schema = #"{"type": "object", "required": ["media"], "properties": {"media": \#(Self.file), "name": {"type": "string"}}}"#
        let output = try Self.output(#"{"application/json": {"schema": \#(schema)}, "multipart/form-data": {"schema": \#(schema)}}"#)
        let text = Shop.all(output).joined()

        #expect(text.contains("HTTP.Body.multipart(Shop.API.Media.Request.Create.self)"))
        #expect(text.contains("public var media: HTTP.Body.Multipart.File\n"))
        #expect(!text.contains("enum Media"))
    }

    @Test
    func `bytes a description gives both as binary and as base64 are one base64 value in JSON`() throws {
        let schema = #"{"type": "object", "required": ["media"], "properties": {"media": \#(Self.file)}}"#
        let text = Shop.all(try Self.output(#"{"application/json": {"schema": \#(schema)}}"#)).joined()

        #expect(text.contains("public var media: IETF.RFC.`4648`.Base64.Bytes\n"))
    }

    @Test
    func `a list whose items are a union is named by the union's own name`() throws {
        let content = ##"""
            {"application/json": {"schema": {"type": "object", "properties": {"input": {"anyOf": [
              {"type": "array", "items": {"$ref": "#/components/schemas/Item"}},
              {"type": "array", "items": {"type": "string"}}]}}}}}
            """##
        let item = #"{"Item": {"anyOf": [{"type": "string"}, {"type": "integer"}]}}"#
        let paths = #"{"/media": {"post": {"requestBody": {"content": \#(content)}, "responses": {}}}}"#
        let text = Shop.all(try Shop.output(paths: paths, schemas: item)).joined()

        #expect(text.contains("case itemList([Shop.Item])"))
    }

    @Test
    func `a member that begins with a digit does not give its type the name of its case`() throws {
        let schema = """
            {"type": "object", "properties": {"machine": {"oneOf": [
              {"type": "object", "required": ["label"], "properties": {"label": {"type": "string", "enum": ["14cpu"]}}},
              {"type": "object", "required": ["label"], "properties": {"label": {"type": "string", "enum": ["turbo"]}}}]}}}
            """
        let text = Shop.all(try Self.output(#"{"application/json": {"schema": \#(schema)}}"#)).joined()

        #expect(text.contains("case _14Cpu(Shop.API.Media.Request.Create.Machine._14Cpu2)"))
        #expect(text.contains("public struct _14Cpu2:"))
    }

    @Test
    func `two lists in a union are named by what their items are`() throws {
        let schema = """
            {"type": "object", "properties": {"embeddings": {"anyOf": [
              {"type": "array", "items": {"type": "array", "items": {"type": "number"}}},
              {"type": "array", "items": {"type": "string"}}]}}}
            """
        let text = Shop.all(try Self.output(#"{"application/json": {"schema": \#(schema)}}"#)).joined()

        #expect(text.contains("case numberLists([[Double]])"))
        #expect(text.contains("case textList([String])"))
    }

    @Test
    func `variants that detail what their base leaves free stay one type each`() throws {
        let schema = """
            {"allOf": [
              {"type": "object", "required": ["kind", "data"], "properties": {"kind": {"type": "string"}, "data": {"type": "object"}}},
              {"oneOf": [
                {"type": "object", "properties": {"kind": {"type": "string", "const": "user.created"}, "data": {"type": "object", "properties": {"email": {"type": "string"}}}}},
                {"type": "object", "properties": {"kind": {"type": "string", "const": "user.deleted"}, "data": {"type": "object", "properties": {"reason": {"type": "string"}}}}}]}]}
            """
        let output = try Self.output(#"{"application/json": {"schema": \#(schema)}}"#)
        let text = Shop.all(output).joined()

        #expect(output.gaps.isEmpty)
        #expect(text.contains("case userCreated("))
        #expect(text.contains("case userDeleted("))
        #expect(text.contains("public var email: String"))
        #expect(text.contains("public var reason: String"))
    }
}
