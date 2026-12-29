import Testing

@testable import OpenAPI_Interface

@Suite struct `OpenAPI.Generator.Encoding Tests` {}

extension `OpenAPI.Generator.Encoding Tests` {

    typealias Encoding = OpenAPI.Generator.Encoding

    @Test(arguments: [
        (Encoding.json, "Int64", "Int64.coder"),
        (.json, "[String?]", "JSON.Array(JSON.Optional(String.coder))"),
        (.json, "[String: [Int64]]", "JSON.Dictionary(JSON.Array(Int64.coder))"),
        (.form(.indexed), "[Int64]", "Form.Array(Int64.fields)"),
        (.form(.repeated), "[Int64]", "Form.Repeated(Int64.fields)"),
        (.reply, "[Int64]", "Form.Repeated(Int64.fields)"),
        (.query, "[Int64]", "Form.Array(Int64.fields)"),
        (.query, "[String: Int64]", "Form.Dictionary(Int64.fields)"),
        (.xml, "Int64", "Int64.markup"),
    ])
    func `the coder of a type is made of the coders of its parts`(encoding: Encoding, type: String, coder: String) {
        #expect(encoding.coder(type) == coder)
    }

    @Test(arguments: [
        ("application/json", "application/xml", "ItemXML", "XML.Coded"),
        ("application/xml", "application/json", "ItemJSON", "JSON.Coded"),
    ])
    func `a type that stands in two formats is written once for each`(first: String, second: String, name: String, conformance: String) throws {
        let item = ##"{"schema": {"$ref": "#/components/schemas/Item"}}"##
        let paths = """
            {"/one": {"get": {"responses": {"200": {"description": "", "content": {"\(first)": \(item)}}}}},
             "/two": {"get": {"responses": {"200": {"description": "", "content": {"\(second)": \(item)}}}}}}
            """
        let output = try `OpenAPI Interface Tests`.output(paths: paths, schemas: #"{"Item": {"type": "object", "properties": {"id": {"type": "string"}}}}"#)

        #expect(try #require(output.types["Types.\(name)"]).contains("public struct \(name): Hashable, Sendable, \(conformance)"))
        #expect(output.types["Types.Item"] != nil)
    }

    @Test(arguments: [
        (#""name": "item", "in": "query", "style": "deepObject", "explode": true"#, "ItemIndexedForm"),
        (#""name": "item", "in": "query""#, "ItemForm"),
    ])
    func `an object in a query is written for the way its lists are sent`(parameter: String, name: String) throws {
        let call = ##"{"get": {"parameters": [{\##(parameter), "schema": {"$ref": "#/components/schemas/Item"}}], "responses": {}}}"##
        let schemas = #"{"Item": {"type": "object", "properties": {"ids": {"type": "array", "items": {"type": "string"}}}}}"#
        let output = try `OpenAPI Interface Tests`.output(paths: #"{"/one": \#(call)}"#, schemas: schemas)

        #expect(output.types["Types.\(name)"] != nil)
    }

    @Test
    func `a choice of types in a header of a reply is written as a form of a reply`() throws {
        let header = ##"{"X-Item": {"schema": {"$ref": "#/components/schemas/Item"}}}"##
        let paths = #"{"/one": {"get": {"responses": {"200": {"description": "", "headers": \#(header)}}}}}"#
        let output = try `OpenAPI Interface Tests`.output(paths: paths, schemas: #"{"Item": {"oneOf": [{"type": "string"}, {"type": "integer"}]}}"#)

        #expect(output.types["Types.ItemReplyForm"] != nil)
    }

    @Test
    func `an object in a form with dotted names is written as such a form`() throws {
        let form = ##"{"schema": {"type": "object", "properties": {"Item": {"$ref": "#/components/schemas/Item"}}}, "x-style": "dotted"}"##
        let paths = #"{"/one": {"post": {"requestBody": {"content": {"application/x-www-form-urlencoded": \#(form)}}, "responses": {}}}}"#
        let output = try `OpenAPI Interface Tests`.output(paths: paths, schemas: #"{"Item": {"type": "object", "properties": {"Id": {"type": "string"}}}}"#)

        #expect(output.types["Types.ItemDottedForm"] != nil)
    }

    @Test(arguments: [("application/json", "Indirect"), ("application/xml", "Nested"), ("application/x-www-form-urlencoded", "Looped")])
    func `a type that holds itself is boxed for its format`(type: String, box: String) throws {
        let paths = ##"{"/one": {"post": {"requestBody": {"required": true, "content": {"\##(type)": {"schema": {"$ref": "#/components/schemas/Node"}}}}, "responses": {}}}}"##
        let schemas = ##"{"Node": {"type": "object", "properties": {"id": {"type": "string"}, "next": {"$ref": "#/components/schemas/Node"}}}}"##
        let text = `OpenAPI Interface Tests`.all(try `OpenAPI Interface Tests`.output(paths: paths, schemas: schemas)).joined()

        #expect(text.contains("Shop.\(box)<"))
    }
}
