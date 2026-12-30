import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Constant Tests` {}

extension `OpenAPI.Generator.Constant Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    static func output(body: String, schemas: String) throws -> String {
        let paths = #"{"/chats": {"post": {"requestBody": {"content": {"application/json": {"schema": \#(body)}}}, "responses": {}}}}"#
        return Shop.all(try Shop.output(paths: paths, schemas: schemas)).joined()
    }
}

extension `OpenAPI.Generator.Constant Tests` {

    @Test
    func `a value that is fixed is no argument, is always written and is checked when read`() throws {
        let text = try Self.output(
            body: ##"{"$ref": "#/components/schemas/Message"}"##,
            schemas: #"""
                {"Message": {"type": "object", "required": ["content", "object", "stored"], "properties": {
                  "content": {"type": "string"},
                  "role": {"type": "string", "const": "system", "default": "system"},
                  "object": {"type": "string", "enum": ["chat.message"]},
                  "stored": {"type": "boolean", "const": true}}}}
                """#
        )

        #expect(text.contains("@Absent(Shop.API.Chats.Request.Create.Role.system)\n        public let role: Shop.API.Chats.Request.Create.Role\n"))
        #expect(text.contains("public enum Role: String, Hashable, Sendable, JSON.Coded, CustomStringConvertible {\n        case system\n    }"))
        #expect(text.contains("case chatMessage = \"chat.message\""))
        #expect(text.contains(#"guard json == .bool(true) else"#))
        #expect(text.contains("public init(content: String) {"))
        #expect(text.contains("self.role = .system\n"))
        #expect(text.contains("private init(content: String, role: Shop.API.Chats.Request.Create.Role, object: Shop.API.Chats.Request.Create.Object, stored: Shop.API.Chats.Request.Create.Stored) {"))
        #expect(text.contains("import Coder_Macros\n"))
    }

    @Test
    func `a named enumeration of one word is one open type, and an argument`() throws {
        let text = try Self.output(
            body: ##"{"$ref": "#/components/schemas/Message"}"##,
            schemas: ##"""
                {"Kind": {"type": "string", "enum": ["PLAIN"], "x-named": true},
                 "Message": {"type": "object", "required": ["kind"], "properties": {
                  "kind": {"$ref": "#/components/schemas/Kind"},
                  "kinds": {"type": "array", "items": {"$ref": "#/components/schemas/Kind"}}}}}
                """##
        )

        #expect(text.contains("public enum Kind: Hashable, Sendable, JSON.Coded, RawRepresentable, CustomStringConvertible {\n        case plain\n        case other(String)\n    }"))
        #expect(text.contains("public init(kind: Shop.Kind, kinds: [Shop.Kind]? = nil) {"))
    }

    @Test
    func `a value the caller may leave out, with no default, stays an argument`() throws {
        let text = try Self.output(
            body: ##"{"$ref": "#/components/schemas/Message"}"##,
            schemas: #"{"Message": {"type": "object", "properties": {"role": {"type": "string", "const": "system"}}}}"#
        )

        #expect(text.contains("public var role: String?\n"))
    }

    @Test
    func `the members of a union are told apart by their fixed values and by the discriminator's mapping`() throws {
        let body = ##"""
            {"anyOf": [{"$ref": "#/components/schemas/System"}, {"$ref": "#/components/schemas/User"},
                       {"$ref": "#/components/schemas/Tool"}],
             "discriminator": {"propertyName": "role", "mapping": {"tool": "#/components/schemas/Tool"}}}
            """##
        let text = try Self.output(
            body: #"{"type": "object", "properties": {"message": \#(body)}}"#,
            schemas: #"""
                {"System": {"type": "object", "required": ["content"], "properties": {"content": {"type": "string"},
                             "role": {"type": "string", "const": "system", "default": "system"}}},
                 "User": {"type": "object", "required": ["content"], "properties": {"content": {"type": "string"},
                           "role": {"type": "string", "enum": ["user"], "default": "user"}}},
                 "Tool": {"type": "object", "required": ["content"], "properties": {"content": {"type": "string"},
                           "role": {"type": "string"}}}}
                """#
        )

        #expect(text.contains(#"json["role"] == .string("system")"#))
        #expect(text.contains(#"json["role"] == .string("user")"#))
        #expect(text.contains(#"json["role"] == .string("tool")"#))
    }

    @Test
    func `a whole number in the discriminator's mapping is compared as a number`() throws {
        let body = ##"""
            {"oneOf": [{"$ref": "#/components/schemas/Done"}, {"$ref": "#/components/schemas/Failed"}],
             "discriminator": {"propertyName": "code", "mapping": {
                "200": "#/components/schemas/Done", "404": "#/components/schemas/Failed", "500": "#/components/schemas/Failed", "later": "#/components/schemas/Done"}}}
            """##
        let text = try Self.output(
            body: #"{"type": "object", "properties": {"result": \#(body)}}"#,
            schemas: #"""
                {"Done": {"type": "object", "required": ["code"], "properties": {"code": {"type": "integer"}}},
                 "Failed": {"type": "object", "required": ["code"], "properties": {"code": {"type": "integer"}}}}
                """#
        )

        #expect(text.contains(#"(json["code"] == .number(200) || json["code"] == .string("later"))"#))
        #expect(text.contains(#"(json["code"] == .number(404) || json["code"] == .number(500))"#))
    }
}
