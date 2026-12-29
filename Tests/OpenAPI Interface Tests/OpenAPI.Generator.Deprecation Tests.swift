import Byte
import IETF_RFC_8259
import OpenAPI
import Testing

@testable import OpenAPI_Interface

@Suite struct `OpenAPI.Generator.Deprecation Tests` {

    private static func described(_ deprecations: String) throws -> IETF.RFC.`8259`.Value {
        let profile = try OpenAPI.Generator.Profile(
            try IETF.RFC.`8259`.Decode.parse(#"{"namespace": "Shop", "deprecations": \#(deprecations)}"#.utf8.map { Byte($0) })
        )
        return try profile.description(
            try IETF.RFC.`8259`.Decode.parse(
                #"""
                {"openapi": "3.1.0", "info": {"title": "", "version": ""}, "paths": {}, "components": {"schemas": {
                  "Item": {"type": "object", "properties": {"note": {"type": "string"}, "state": {"$ref": "#/components/schemas/State"}}},
                  "Order": {"allOf": [{"$ref": "#/components/schemas/Item"}, {"type": "object", "properties": {"count": {"type": "integer"}}}]},
                  "State": {"type": "string", "enum": ["new", "used"], "x-named": true}}}}
                """#.utf8.map { Byte($0) }
            )
        )
    }

    @Test
    func `a property, one of an extension and a value are marked with their reasons`() throws {
        let schemas = try Self.described(#"{"Item": {"state": "a"}, "Order": {"count": "b"}, "State": {"used": "c", "new": "d"}}"#)["components"]?["schemas"]
        #expect(schemas?["Item"]?["properties"]?["state"] == ["$ref": "#/components/schemas/State", "x-deprecated": "a"])
        #expect(schemas?["Item"]?["properties"]?["note"]?["x-deprecated"] == nil)
        #expect(schemas?["Order"]?["allOf"]?.array?.last?["properties"]?["count"]?["x-deprecated"] == "b")
        #expect(schemas?["State"]?["x-deprecated"] == ["used": "c", "new": "d"])
    }

    @Test(arguments: [#"{"Item": {"gone": "a"}}"#, #"{"State": {"gone": "a"}}"#, #"{"Gone": {"a": "a"}}"#])
    func `a name the description does not hold is refused`(_ deprecations: String) {
        #expect(throws: OpenAPI.Error.self) { try Self.described(deprecations) }
    }

    @Test
    func `every initializer and coder of a type with a deprecated property is silent`() throws {
        let document = try OpenAPI.Document(
            try IETF.RFC.`8259`.Decode.parse(
                #"""
                {"openapi": "3.1.0", "info": {"title": "", "version": ""}, "paths": {"/items": {"post": {"operationId": "add", "requestBody": {"required": true,
                  "content": {"application/xml": {"schema": {"$ref": "#/components/schemas/Item"}}}}, "responses": {"204": {"description": ""}}}}},
                 "components": {"schemas": {"Item": {"type": "object", "xml": {"name": "Item"}, "required": ["kind"],
                  "properties": {"kind": {"type": "string", "const": "item"}, "note": {"type": "string", "x-deprecated": "Use title."}}}}}}
                """#.utf8.map { Byte($0) }
            )
        )
        let text = try OpenAPI.Generator(document, profile: .init(namespace: "Shop")).output().modules().flatMap { $0.files.map(\.element) }.joined()
        let silence = "@diagnose(DeprecatedDeclaration, as: ignored)\n"
        #expect(text.contains("@available(*, deprecated, message: \"Use title.\")\n        public var note: String?"))
        #expect(text.contains(silence + "        public init("))
        #expect(text.contains(silence + "        private init("))
        #expect(text.contains(silence + "    public static var markup"))
    }
}
