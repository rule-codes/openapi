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
    func `a schema of several kinds is a choice of them, each with what limits it`() throws {
        let schema = """
            {"type": "object", "required": ["score", "ids"], "properties": {
              "score": {"type": ["number", "string", "null"]}, "size": {"type": ["integer", "number"]},
              "ids": {"type": ["array", "string"], "items": {"type": "integer"}},
              "values": {"type": "array", "items": {"type": ["string", "number", "boolean", "null"]}}}}
            """
        let text = Shop.all(try Self.output(#"{"application/json": {"schema": \#(schema)}}"#)).joined()

        #expect(text.contains("public var score: Shop.API.Media.Request.Create.Score?\n"))
        #expect(text.contains("case number(Double)"))
        #expect(text.contains("public var size: Double?\n"))
        #expect(text.contains("public var ids: Shop.API.Media.Request.Create.Ids\n"))
        #expect(text.contains("case list([Int64])"))
        #expect(text.contains("public var values: [Shop.API.Media.Request.Create.Values?]?\n"))
        #expect(text.contains("case flag(Bool)"))
    }

    @Test
    func `the kinds a member lists are cases of the choice that holds the member`() throws {
        let schema = """
            {"type": "object", "properties": {"value": {"oneOf": [
              {"type": ["string", "number", "boolean"]}, {"type": "object", "additionalProperties": {"type": "string"}}]}}}
            """
        let text = Shop.all(try Self.output(#"{"application/json": {"schema": \#(schema)}}"#)).joined()

        #expect(text.contains("case text(String)"))
        #expect(text.contains("case number(Double)"))
        #expect(text.contains("case flag(Bool)"))
        #expect(!text.contains("enum `Any`"))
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

extension `OpenAPI.Generator.Union Tests` {

    private static func mode(types: OpenAPI.Map<String> = [:]) throws -> OpenAPI.Generator.Output {
        let reply = ##"{"200": {"description": "", "content": {"application/json": {"schema": {"$ref": "#/components/schemas/files.Mode"}}}}}"##
        let tag = { (words: String) in #"{"type": "object", "required": ["tag"], "properties": {"tag": {"type": "string", \#(words)}}}"# }
        let schemas = ##"""
            {"files.Mode": {"oneOf": [
               {"$ref": "#/components/schemas/files.Mode.add"}, {"$ref": "#/components/schemas/files.Mode.not_found"},
               {"$ref": "#/components/schemas/Update"}, {"$ref": "#/components/schemas/files.Mode.other"}]},
             "files.Mode.add": \##(tag(#""enum": ["add"]"#)), "files.Mode.not_found": \##(tag(#""enum": ["not_found"]"#)),
             "Update": \##(tag(#""enum": ["update"]"#)), "files.Mode.other": \##(tag(#""not": {"enum": ["add", "not_found", "update"]}"#))}
            """##
        return try Shop.output(paths: #"{"/mode": {"get": {"responses": \#(reply)}}}"#, schemas: schemas, profile: .init(namespace: "Shop", types: types))
    }

    @Test
    func `a member named within its choice gives its case the rest of the name`() throws {
        let cases = try #require(try Self.mode().record.cases["Shop.FilesMode"])

        #expect(cases["files.Mode.add"] == "add")
        #expect(cases["files.Mode.not_found"] == "notFound")
        #expect(cases["Update"] == "update")
    }

    @Test
    func `the name the profile gives such a member's type gives its case too`() throws {
        let cases = try Self.mode(types: ["files.Mode.add": "FilesModeInsert", "files.Mode.not_found": "Missing"]).record.cases["Shop.FilesMode"]

        #expect(cases?["files.Mode.add"] == "insert")
        #expect(cases?["files.Mode.not_found"] == "missing")
    }

    @Test
    func `a member that states only the tags it does not have is what other holds`() throws {
        let output = try Self.mode()

        #expect(output.record.cases["Shop.FilesMode"]?["files.Mode.other"] == nil)
        #expect(output.types["Types.FilesModeOther"] == nil)
        #expect(output.gaps.isEmpty)
        #expect(output.types["Types.FilesMode"]?.contains("return .other(json)") == true)
    }

    @Test(arguments: [("files.ModeRequest", "add"), ("files.Modes", "filesModeAdd"), ("files.Choice", "filesModeAdd"), ("files", "filesModeAdd")])
    func `a choice named after another gives its members the names they have within that one`(choice: String, name: String) throws {
        let reply = ##"{"200": {"description": "", "content": {"application/json": {"schema": {"$ref": "#/components/schemas/\##(choice)"}}}}}"##
        let tag = { (word: String) in #"{"type": "object", "required": ["tag"], "properties": {"tag": {"type": "string", "enum": ["\#(word)"]}}}"# }
        let schemas = ##"""
            {"\##(choice)": {"oneOf": [{"$ref": "#/components/schemas/files.Mode.add"}, {"$ref": "#/components/schemas/files.Mode.update"}]},
             "files.Mode.add": \##(tag("add")), "files.Mode.update": \##(tag("update"))}
            """##
        let output = try Shop.output(paths: #"{"/mode": {"get": {"responses": \#(reply)}}}"#, schemas: schemas)

        #expect(output.record.cases.map(\.element).contains { $0["files.Mode.add"] == name })
    }

    @Test(arguments: [(100, 1, false), (101, 2, true), (250, 3, true)])
    func `a choice of many members is written in groups, which the compiler can check`(count: Int, groups: Int, isGrouped: Bool) throws {
        let reply = ##"{"200": {"description": "", "content": {"application/json": {"schema": {"$ref": "#/components/schemas/Event"}}}}}"##
        let events = (0..<count).map { "e\($0)" }
        let schemas = events.map { ##""Event.\##($0)": {"type": "object", "required": ["tag"], "properties": {"tag": {"type": "string", "enum": ["\##($0)"]}}}"## }
        let members = events.map { ##"{"$ref": "#/components/schemas/Event.\##($0)"}"## }
        let output = try Shop.output(
            paths: #"{"/events": {"get": {"responses": \#(reply)}}}"#,
            schemas: #"{"Event": {"oneOf": [\#(members.joined(separator: ", "))]}, \#(schemas.joined(separator: ", "))}"#
        )
        let text = try #require(output.types["Types.Event"])

        #expect(text.ranges(of: "switch value {").count == groups)
        #expect(text.contains("throw .unknown") == isGrouped)
        #expect(text.contains("if case .other(let value) = value { return value }\n                switch value {\n                case .e0(let value): ") == isGrouped)
        #expect(text.ranges(of: "(let value): ").count == count + (isGrouped ? 0 : 1))
    }
}
