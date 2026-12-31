import Byte
import IETF_RFC_8259
import OpenAPI
import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Directions Tests` {

    private static func described(_ schemas: String, _ operations: String, isAsked: Bool = true) throws -> IETF.RFC.`8259`.Value {
        let text = #"{"openapi": "3.1.0", "info": {"title": "", "version": ""}, "paths": {"/a": \#(operations)}, "components": {"schemas": \#(schemas)}}"#
        return try OpenAPI.Generator.Profile(namespace: "Shop", directions: isAsked)
            .description(try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) }))
    }

    private static func sent(_ name: String) -> String {
        ##""requestBody": {"content": {"application/json": {"schema": {"$ref": "#/components/schemas/\##(name)"}}}}"##
    }

    private static func answered(_ name: String) -> String {
        ##""responses": {"200": {"description": "", "content": {"application/json": {"schema": {"$ref": "#/components/schemas/\##(name)"}}}}}"##
    }

    private static let order = ##"""
        {"Order": {"type": "object", "required": ["id", "secret", "lines"], "properties": {
           "id": {"type": "integer", "readOnly": true}, "secret": {"type": "string", "writeOnly": true}, "by": {"$ref": "#/components/schemas/User", "readOnly": true},
           "lines": {"type": "array", "items": {"$ref": "#/components/schemas/Line"}}, "place": {"$ref": "#/components/schemas/Place"}}},
         "Line": {"type": "object", "required": ["id"], "properties": {"id": {"type": "integer", "readOnly": true}, "count": {"type": "integer"}}},
         "Place": {"type": "object", "properties": {"city": {"type": "string"}}},
         "User": {"type": "object", "required": ["id"], "properties": {"id": {"type": "integer", "readOnly": true}}}}
        """##

    @Test
    func `a schema that is sent and answered has one type for each, and so has one within it`() throws {
        let given = try Self.described(Self.order, "{\"post\": {\(Self.sent("Order")), \(Self.answered("Order"))}}")
        let schemas = given["components"]?["schemas"]

        #expect(schemas?.object?.map(\.key) == ["Order", "Line", "Place", "User", "OrderRequest", "LineRequest"])
        #expect(schemas?["Order"]?["required"] == ["id", "lines"])
        #expect(schemas?["Order"]?["properties"]?.object?.map(\.key) == ["id", "by", "lines", "place"])
        #expect(schemas?["Order"]?["properties"]?["lines"]?["items"] == ["$ref": "#/components/schemas/Line"])
        #expect(schemas?["OrderRequest"]?["required"] == ["secret", "lines"])
        #expect(schemas?["OrderRequest"]?["properties"]?.object?.map(\.key) == ["secret", "lines", "place"])
        #expect(schemas?["OrderRequest"]?["properties"]?["lines"]?["items"] == ["$ref": "#/components/schemas/LineRequest"])
        #expect(schemas?["OrderRequest"]?["properties"]?["place"] == ["$ref": "#/components/schemas/Place"])
        #expect(schemas?["LineRequest"]?["required"] == nil)
        let content = given["paths"]?["/a"]?["post"]?["requestBody"]?["content"]?["application/json"]?["schema"]
        #expect(content == ["$ref": "#/components/schemas/OrderRequest"])
        let reply = given["paths"]?["/a"]?["post"]?["responses"]?["200"]?["content"]?["application/json"]?["schema"]
        #expect(reply == ["$ref": "#/components/schemas/Order"])
    }

    @Test
    func `a schema that is only sent, or only answered, keeps its name`() throws {
        let sent = try Self.described(Self.order, "{\"post\": {\(Self.sent("Line")), \"responses\": {}}}")["components"]?["schemas"]
        #expect(sent?.object?.count == 4)
        #expect(sent?["Line"]?["properties"]?.object?.map(\.key) == ["count"])
        #expect(sent?["Order"]?["properties"]?.object?.count == 5)
        let answered = try Self.described(Self.order, "{\"get\": {\(Self.answered("Order"))}}")["components"]?["schemas"]
        #expect(answered?.object?.count == 4)
        #expect(answered?["Order"]?["required"] == ["id", "lines"])
    }

    @Test
    func `a choice names the members that are sent, and a taken name gets a number`() throws {
        let schemas = ##"""
            {"Item": {"oneOf": [{"$ref": "#/components/schemas/Book"}, {"$ref": "#/components/schemas/Film"}],
               "discriminator": {"propertyName": "kind", "mapping": {"book": "#/components/schemas/Book", "film": "#/components/schemas/Film"}}},
             "Book": {"type": "object", "required": ["kind", "id"], "properties": {"kind": {"type": "string", "const": "book"}, "id": {"type": "integer", "readOnly": true}}},
             "BookRequest": {"type": "object"},
             "Film": {"type": "object", "required": ["kind"], "properties": {"kind": {"type": "string", "const": "film"}}}}
            """##
        let given = try Self.described(schemas, "{\"put\": {\(Self.sent("Item")), \(Self.answered("Item"))}}")["components"]?["schemas"]

        #expect(given?["ItemRequest"]?["oneOf"] == [["$ref": "#/components/schemas/BookRequest2"], ["$ref": "#/components/schemas/Film"]])
        #expect(given?["ItemRequest"]?["discriminator"]?["mapping"]?["book"] == "#/components/schemas/BookRequest2")
        #expect(given?["Item"]?["discriminator"]?["mapping"]?["book"] == "#/components/schemas/Book")
    }

    @Test
    func `a schema that a listed or a shared parameter names is answered as well as sent`() throws {
        let parameter = ##"{"name": "q", "in": "query", "schema": {"$ref": "#/components/schemas/Line"}}"##
        let text = ##"""
            {"openapi": "3.1.0", "info": {"title": "", "version": ""},
             "paths": {"/a": {"post": {"parameters": [\##(parameter)], \##(Self.sent("Order")), "responses": {}}}},
             "components": {"parameters": {"q": {"name": "p", "in": "query", "schema": {"$ref": "#/components/schemas/User"}}}, "schemas": \##(Self.order)}}
            """##
        let given = try OpenAPI.Generator.Profile(namespace: "Shop", directions: true)
            .description(try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) }))

        #expect(given["components"]?["schemas"]?["LineRequest"]?["properties"]?.object?.map(\.key) == ["count"])
        #expect(given["components"]?["schemas"]?["Line"]?["properties"]?.object?.map(\.key) == ["id", "count"])
    }

    @Test
    func `a property named after a word of the schema language is a property`() throws {
        let schemas =
            #"{"Form": {"type": "object", "required": ["required"], "properties": {"required": {"type": "boolean", "readOnly": true}, "properties": {"type": "object", "properties": {"id": {"type": "string", "readOnly": true}}}}}}"#
        let given = try Self.described(schemas, "{\"put\": {\(Self.sent("Form")), \(Self.answered("Form"))}}")["components"]?["schemas"]?["FormRequest"]

        #expect(given?["required"] == nil)
        #expect(given?["properties"] == ["properties": ["type": "object", "properties": [:]]])
    }

    @Test
    func `without the entry nothing changes`() throws {
        let given = try Self.described(Self.order, "{\"post\": {\(Self.sent("Order")), \(Self.answered("Order"))}}", isAsked: false)
        #expect(given["components"]?["schemas"]?["Order"]?["properties"]?.object?.count == 5)
        #expect(given["components"]?["schemas"]?.object?.count == 4)
    }
}
