import Testing

@testable import OpenAPI_Interface

@Suite struct `OpenAPI.Generator.Contracts Tests` {}

extension `OpenAPI.Generator.Contracts Tests` {

    static func asked(_ name: String, _ schema: String) -> String {
        #"{"name": "\#(name)", "in": "query", "schema": \#(schema)}"#
    }

    static func text(_ output: OpenAPI.Generator.Output) -> String {
        output.modules().flatMap { $0.files.map(\.element) }.joined()
    }

    static func call(_ method: String, _ path: String, _ parameters: [String]) throws -> String {
        let operation = `OpenAPI Interface Tests`.operation(reply: nil, #""parameters": [\#(parameters.joined(separator: ", "))], "#)
        return text(try `OpenAPI Interface Tests`.output(paths: "{\"\(path)\": {\"\(method)\": \(operation)}}"))
    }

    static let list = #"{"type": "array", "items": {"type": "string"}}"#
}

extension `OpenAPI.Generator.Contracts Tests` {

    @Test
    func `a query list with a minimum is refused below it`() throws {
        let text = try Self.call("get", "/posts", [Self.asked("ids", #"{"type": "array", "minItems": 2, "items": {"type": "string"}}"#)])

        #expect(text.contains(#".minimum(2, "ids") { $0.ids?.count }"#))
    }

    @Test(arguments: [("delete", "/posts"), ("post", "/posts/cancel"), ("post", "/posts/bulk-delete")])
    func `a query list of a call that deletes or cancels is refused when empty`(method: String, path: String) throws {
        let text = try Self.call(method, path, [Self.asked("ids", Self.list)])

        #expect(text.contains(#".minimum(1, "ids") { $0.ids?.count }"#))
    }

    @Test(arguments: [
        (#""schema": {"type": "array", "minItems": 1, "items": {"type": "string"}}, "explode": false"#, "$0.ids?.elements.count"),
        (#""content": {"application/json": {"schema": {"type": "array", "minItems": 1, "items": {"type": "string"}}}}"#, "$0.ids?.value.count"),
        (#""required": true, "schema": {"type": "array", "minItems": 1, "items": {"type": "string"}}"#, "$0.ids.count"),
    ])
    func `the minimum of a query list is asked where its type holds the items`(rest: String, count: String) throws {
        let text = try Self.call("get", "/posts", [#"{"name": "ids", "in": "query", \#(rest)}"#])

        #expect(text.contains(#".minimum(1, "ids") { \#(count) }"#))
    }

    @Test(arguments: [#"{"type": "object", "additionalProperties": {"type": "string"}}"#, #"{"type": "string"}"#])
    func `a query value that is no list has no minimum`(schema: String) throws {
        #expect(try !Self.call("delete", "/posts", [Self.asked("ids", schema)]).contains(".minimum("))
    }

    @Test(arguments: ["get", "post"])
    func `a query list without a minimum may be empty on another call`(method: String) throws {
        let text = try Self.call(method, "/posts", [Self.asked("ids", Self.list)])

        #expect(!text.contains(".minimum("))
    }

    @Test
    func `a family of headers takes the name the profile states`() throws {
        let header = #"{"name": "X-Meta-*", "in": "header", "schema": {"type": "string"}}"#
        let paths = "{\"/items\": {\"get\": \(`OpenAPI Interface Tests`.operation(reply: nil, "\"parameters\": [\(header)], "))}}"
        let profile = OpenAPI.Generator.Profile(namespace: "Shop", properties: ["X-Meta-*": "metadata"])
        let text = Self.text(try `OpenAPI Interface Tests`.output(paths: paths, profile: profile))

        #expect(text.contains("public var metadata: [String: String]\n"))
        #expect(!text.contains("xMeta"))
    }

    @Test
    func `a module that declares a format of its own neither exports nor imports itself, and none twice`() throws {
        let paths = "{\"/items\": {\"get\": \(`OpenAPI Interface Tests`.operation(reply: #"{"type": "string", "format": "did"}"#))}}"
        let value = try IETF.RFC.`8259`.Decode.parse(
            #"{"namespace": "Shop", "formatTypes": {"did": {"type": "Shop.DID", "module": "Shop_Types", "json": "Shop_Types", "form": "Shop_Types"}}}"#
                .utf8.map { Byte($0) }
        )
        let profile = try OpenAPI.Generator.Profile(value)

        for module in try `OpenAPI Interface Tests`.output(paths: paths, profile: profile).modules() {
            let own = module.name.replacing(" ", with: "_")
            for (_, file) in module.files {
                let imported = file.split(separator: "\n").filter { $0.contains("import ") }
                #expect(Set(imported).count == imported.count)
                #expect(!imported.contains { $0.hasSuffix("import \(own)") })
            }
        }
    }

    @Test(arguments: [[#"{"type": "string"}"#, #"{"type": "string", "enum": ["all"]}"#], [#"{"type": "string", "enum": ["all"]}"#, #"{"type": "string"}"#]])
    func `a text with fixed values is read before a free text`(members: [String]) throws {
        let body = #""requestBody": {"content": {"application/json": {"schema": {"type": "object", "properties": {"scope": {"oneOf": [\#(members.joined(separator: ", "))]}}}}}}, "#
        let paths = "{\"/items\": {\"post\": \(`OpenAPI Interface Tests`.operation(reply: nil, body))}}"
        let text = Self.text(try `OpenAPI Interface Tests`.output(paths: paths))
        let narrow = try #require(text.firstRange(of: "if json.isString && ["))
        let free = try #require(text.firstRange(of: "if json.isString {"))

        #expect(narrow.lowerBound < free.lowerBound)
    }

    static func upload(_ encoding: String) throws -> String {
        let schema = #"{"type": "object", "properties": {"file": {"type": "string", "format": "binary"}, "meta": {"type": "object"}}}"#
        let body = #""requestBody": {"content": {"multipart/form-data": {"schema": \#(schema)\#(encoding)}}}, "#
        let paths = "{\"/items\": {\"post\": \(`OpenAPI Interface Tests`.operation(reply: nil, body))}}"
        return text(try `OpenAPI Interface Tests`.output(paths: paths))
    }

    @Test
    func `a related body takes its root typed and its media as one part`() throws {
        let root = #"{"type": "object", "properties": {"name": {"type": "string"}}}"#
        let schema = #"{"type": "object", "properties": {"metadata": \#(root), "media": {"type": "string", "format": "binary"}}}"#
        let body = #""requestBody": {"content": {"multipart/related": {"schema": \#(schema)}}}, "#
        let paths = "{\"/items\": {\"post\": \(`OpenAPI Interface Tests`.operation(reply: nil, body))}}"
        let text = Self.text(try `OpenAPI Interface Tests`.output(paths: paths))

        #expect(text.contains("HTTP.Body.Multipart.Related<"))
        #expect(text.contains("HTTP.Body.related(HTTP.Body.JSON("))
        #expect(text.contains("import HTTP_Router_Multipart"))
        #expect(text.contains("import HTTP_Router_JSON"))
    }

    @Test(arguments: ["", #", "encoding": {"meta": {"contentType": "application/json"}}"#])
    func `an object in a multipart body is one part of JSON`(encoding: String) throws {
        let text = try Self.upload(encoding)

        #expect(text.contains("public var meta: Shop.Encoded<"))
        #expect(text.contains(#"public static var contentTypes: [String: String] { ["meta": "application/json"] }"#))
    }

    @Test
    func `a text of JSON that the description states is sent as it is, as a part of that type`() throws {
        let schema = #"{"type": "object", "properties": {"file": {"type": "string", "format": "binary"}, "meta": {"type": "string"}}}"#
        let body = #""requestBody": {"content": {"multipart/form-data": {"schema": \#(schema), "encoding": {"meta": {"contentType": "application/json"}}}}}, "#
        let paths = "{\"/items\": {\"post\": \(`OpenAPI Interface Tests`.operation(reply: nil, body))}}"
        let text = Self.text(try `OpenAPI Interface Tests`.output(paths: paths))

        #expect(text.contains("public var meta: String?\n"))
        #expect(!text.contains("Encoded<"))
        #expect(text.contains(#"public static var contentTypes: [String: String] { ["meta": "application/json"] }"#))
    }

    @Test
    func `a field of a form that the description states as JSON is one text of it`() throws {
        let schema = #"{"type": "object", "properties": {"meta": {"type": "object"}, "note": {"type": "string"}}}"#
        let encoding = #"{"meta": {"contentType": "application/json"}, "note": {"contentType": "application/json"}}"#
        let body = #""requestBody": {"content": {"application/x-www-form-urlencoded": {"schema": \#(schema), "encoding": \#(encoding)}}}, "#
        let paths = "{\"/items\": {\"post\": \(`OpenAPI Interface Tests`.operation(reply: nil, body))}}"
        let text = Self.text(try `OpenAPI Interface Tests`.output(paths: paths))

        #expect(text.contains("public var meta: Shop.Encoded<JSON>?"))
        #expect(text.contains("public var note: String?\n"))
        #expect(text.contains("extension Shop.Encoded: Form.Coded"))
    }

    @Test
    func `an object whose encoding the description states keeps its form fields`() throws {
        let text = try Self.upload(#", "encoding": {"meta": {"style": "deepObject", "explode": true}}"#)

        #expect(!text.contains("Encoded<"))
        #expect(!text.contains("contentTypes"))
    }
}

extension `OpenAPI.Generator.Contracts Tests` {

    @Test(arguments: [
        (#"["count", "note"]"#, "@Coded(keys: .snake)"),
        (#"["count"]"#, "@Coded(keys: .snake, nulls: .omitted)"),
    ])
    func `a value that must be sent and may be null is written as null`(required: String, attribute: String) throws {
        let schema = #"{"type": "object", "required": \#(required), "properties": {"count": {"type": "integer"}, "note": {"type": "string", "nullable": true}}}"#
        let body = #""requestBody": {"content": {"application/json": {"schema": \#(schema)}}}, "#
        let paths = "{\"/items\": {\"post\": \(`OpenAPI Interface Tests`.operation(reply: nil, body))}}"
        let text = Self.text(try `OpenAPI Interface Tests`.output(paths: paths))

        #expect(text.contains("    \(attribute)\n    public struct Create"))
        #expect(text.contains("public var note: String?\n"))
    }

    @Test(arguments: [
        ("", "[String]?"),
        (#", "encoding": {"tags": {"explode": false}}"#, "Shop.Joined<String>?"),
        (#", "encoding": {"tags": {"style": "form", "explode": true}}"#, "[String]?"),
    ])
    func `a list in a form body is joined by commas where the description's encoding says so`(encoding: String, type: String) throws {
        let schema = #"{"type": "object", "properties": {"tags": {"type": "array", "items": {"type": "string"}}}}"#
        let body = #""requestBody": {"content": {"application/x-www-form-urlencoded": {"schema": \#(schema)\#(encoding)}}}, "#
        let paths = "{\"/items\": {\"post\": \(`OpenAPI Interface Tests`.operation(reply: nil, body))}}"
        let text = Self.text(try `OpenAPI Interface Tests`.output(paths: paths))

        #expect(text.contains("public var tags: \(type)\n"))
    }

    @Test
    func `a path value that two calls take from the same choice of values is one type`() throws {
        let id = #"{"name": "id", "in": "path", "required": true, "schema": {"oneOf": [{"type": "string"}, {"type": "integer"}]}}"#
        let call = `OpenAPI Interface Tests`.operation(reply: nil, "\"parameters\": [\(id)], ")
        let output = try `OpenAPI Interface Tests`.output(paths: "{\"/items/{id}\": {\"get\": \(call), \"delete\": \(call)}}")

        #expect(output.gaps.isEmpty)
        #expect(output.record.operations["GET /items/{id}"] == "items.get(id:)")
        #expect(output.record.operations["DELETE /items/{id}"] == "items.delete(id:)")
    }

    @Test
    func `a reply of a JSON media type is no raw reply`() {
        #expect(OpenAPI.Generator.Raw(reply: "application/json; charset=utf-8", format: nil) == nil)
    }
}
