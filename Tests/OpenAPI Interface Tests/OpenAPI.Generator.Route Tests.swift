import Testing

@testable import OpenAPI_Interface

@Suite struct `OpenAPI.Generator.Route Tests` {}

extension `OpenAPI.Generator.Route Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    static func text(_ output: OpenAPI.Generator.Output) -> String { Shop.all(output).joined() }

    static func value(_ name: String, _ schema: String) -> String {
        #"{"name": "\#(name)", "in": "path", "required": true, "schema": \#(schema)}"#
    }

    static func get(_ parameters: String...) -> String { #"{"parameters": [\#(parameters.joined(separator: ", "))], "responses": {}}"# }

    static func refusals(_ paths: String, _ profile: OpenAPI.Generator.Profile) -> [String] {
        let error = #expect(throws: OpenAPI.Generator.Error.self) { try Shop.output(paths: paths, profile: profile) }
        guard case .profile(let refusals)? = error else { return [] }
        return refusals.map(\.description)
    }
}

extension `OpenAPI.Generator.Route Tests` {

    @Test(arguments: [
        (#"{"type": "integer"}"#, #"{"type": "integer"}"#, "Int64"),
        (#"{"type": "integer", "format": "int32"}"#, #"{"type": "integer", "format": "int32"}"#, "Int32"),
        (#"{"type": "integer", "format": "int32"}"#, #"{"type": "integer", "format": "int64"}"#, "Int64"),
        (#"{"type": "integer", "format": "int32"}"#, #"{"type": "integer", "format": "uint32"}"#, "Int64"),
        (#"{"type": "integer", "format": "int64"}"#, #"{"type": "integer", "format": "uint64"}"#, "UInt64"),
        (#"{"type": "integer", "format": "uint64"}"#, #"{"type": "integer", "format": "int64"}"#, "UInt64"),
        (#"{"type": "boolean"}"#, #"{"type": "boolean"}"#, "Bool"),
        (#"{"type": "number"}"#, #"{"type": "number"}"#, "Double"),
        (#"{"type": "number"}"#, #"{"type": "integer"}"#, "String"),
        (#"{"type": "integer"}"#, #"{"type": "string"}"#, "String"),
        (#"{"type": "string"}"#, #"{"type": "integer"}"#, "String"),
        (#"{"oneOf": [{"type": "string"}, {"type": "integer"}]}"#, #"{"oneOf": [{"type": "integer"}, {"type": "boolean"}]}"#, "String"),
    ])
    func `a path value has one type that holds what each call at its place takes`(one: String, other: String, type: String) throws {
        let calls = #"{"get": \#(Self.get(Self.value("id", one))), "delete": \#(Self.get(Self.value("id", other)))}"#
        let text = Self.text(try Shop.output(paths: #"{"/items/{id}": \#(calls)}"#))

        #expect(text.contains("func get(id: \(type)) async"))
        #expect(text.contains("func delete(id: \(type)) async"))
    }

    @Test
    func `each path value that is a choice of types has a type of its own, in the order of the places`() throws {
        let one = Self.get(Self.value("id", #"{"oneOf": [{"type": "string"}, {"type": "integer"}]}"#))
        let other = Self.get(Self.value("id", #"{"oneOf": [{"type": "integer"}, {"type": "boolean"}]}"#))
        let output = try Shop.output(paths: #"{"/items/{id}": {"get": \#(one)}, "/boxes/{id}": {"get": \#(other)}}"#)

        #expect(try #require(output.contracts["API.Boxes"]).contains("func get(id: Shop.IdForm) async"))
        #expect(try #require(output.contracts["API.Items"]).contains("func get(id: Shop.Id2Form) async"))
    }

    @Test
    func `a call whose name an area below already has takes the name of its last value or word too`() throws {
        let none = #"{"responses": {}}"#
        let paths = #"{"/items": {"get": \#(none)}, "/items/{id}": {"get": \#(none)}, "/items/get": {"put": \#(none)}, "/": {"get": \#(none)}, "/get": {"put": \#(none)}}"#
        let output = try Shop.output(paths: paths)

        #expect(output.record.operations["GET /items"] == "items.getItems()")
        #expect(output.record.operations["GET /items/{id}"] == "items.getId(id:)")
        #expect(output.record.operations["GET /"] == "getEmpty()")
    }

    @Test
    func `calls of one name are told apart by as few labels as it takes`() throws {
        let none = #"{"responses": {}}"#
        let paths = ["{a}", "{a}/{b}", "{a}/{b}/{c}", "{d}/{e}/{f}"].map { #""/items/\#($0)": {"get": \#(none)}"# }
        let text = Self.text(try Shop.output(paths: "{\(paths.joined(separator: ", "))}"))

        for name in ["GetA", "GetAB", "GetABC", "GetD"] { #expect(text.contains("extension Shop.API.Items.\(name): HTTP.Acknowledged {\n")) }
    }

    @Test
    func `a call named init is escaped where it is a type`() throws {
        let text = Self.text(try Shop.output(paths: #"{"/items/{id}/init": {"post": {"responses": {}}}}"#))

        #expect(text.contains("func `init`(id: String) async"))
        #expect(text.contains("extension Shop.API.Items.`init`: HTTP.Acknowledged {\n"))
    }

    @Test
    func `an area named like a type of the standard library names its interface in full`() throws {
        let text = Self.text(try Shop.output(paths: #"{"/error": {"get": {"responses": {}}}, "/item": {"get": {"responses": {}}}}"#))

        #expect(text.contains("public struct Error: Shop.API.Error.Interface, Sendable {"))
        #expect(text.contains("public struct Item: Item.Interface, Sendable {"))
    }

    @Test
    func `an area below a call that is a function does not take a name @Interface gives that call`() throws {
        let none = #"{"responses": {}}"#
        let paths = #"{"/items/{id}/cancel": {"post": \#(none)}, "/items/{id}/cancel/input": {"get": \#(none)}, "/items/{id}/cancel/note": {"get": \#(none)}, "/input": {"get": \#(none)}}"#
        let output = try Shop.output(paths: paths)

        #expect(output.record.operations["GET /items/{id}/cancel/input"] == "items.cancel.inputValue.get(id:)")
        #expect(output.record.operations["GET /items/{id}/cancel/note"] == "items.cancel.note.get(id:)")
        #expect(output.record.operations["GET /input"] == "input.get()")
    }

    @Test
    func `a query type keeps the name of a call that ends in the word, unless another call has it`() throws {
        let asked = #"{"parameters": [{"name": "a", "in": "query", "schema": {"type": "string"}}], "responses": {}}"#
        let paths = #"{"/items": {"get": \#(asked), "post": \#(asked)}}"#
        let alone = Self.text(try Shop.output(paths: paths, profile: .init(namespace: "Shop", operations: ["GET /items": "list", "POST /items": "findQuery"])))
        let both = Self.text(try Shop.output(paths: paths, profile: .init(namespace: "Shop", operations: ["GET /items": "find", "POST /items": "findQuery"])))

        #expect(alone.contains("func findQuery(_ query: Shop.API.Items.Request.FindQuery) async"))
        #expect(both.contains("func find(_ query: Shop.API.Items.Request.FindQuery) async"))
        #expect(both.contains("func findQuery(_ query: Shop.API.Items.Request.FindQuery2) async"))
    }
}

extension `OpenAPI.Generator.Route Tests` {

    @Test
    func `a value of several segments states what follows it and what ends it`() throws {
        let call = Self.get(Self.value("path", #"{"type": "string"}"#))
        let profile = OpenAPI.Generator.Profile(namespace: "Shop", spelling: .init(ending: ".json"), reserved: ["path"])
        let text = Self.text(try Shop.output(paths: #"{"/files/{path}.json": {"get": \#(call)}, "/files/{path}/a/b": {"get": \#(call)}, "/files/{path}": {"get": \#(call)}}"#, profile: profile))

        #expect(text.contains("        HTTP.Segments.Reserved<String>(ending: \".json\")\n"))
        #expect(text.contains("        HTTP.Segments.Reserved<String>(following: 2)\n"))
        #expect(text.contains("        HTTP.Segments.Reserved<String>()\n"))
    }

    @Test
    func `a long path writes each value with the one word before it, and the last with its ending`() throws {
        let path = "/a/{b}/c/{d}/e/f/{g}/h/i/j/{k}.json"
        let text = Self.text(try Shop.output(paths: #"{"\#(path)": {"get": {"responses": {}}}}"#, profile: .init(namespace: "Shop", spelling: .init(ending: ".json"))))

        #expect(
            text.contains(
                """
                        HTTP.Segment.Value<String>(after: "a")
                        HTTP.Segment.Value<String>(after: "c")
                        "e/f"
                        \\.g
                        "h/i/j"
                        HTTP.Segment.Value<String>(ending: ".json")

                """
            )
        )
    }

    @Test
    func `the last value of a long path states its word and its ending in one part`() throws {
        let path = "/a/b/c/d/e/f/{g}/h/i/j/{k}/l/{m}.json"
        let text = Self.text(try Shop.output(paths: #"{"\#(path)": {"get": {"responses": {}}}}"#, profile: .init(namespace: "Shop", spelling: .init(ending: ".json"))))

        #expect(text.contains(#"        HTTP.Segment.Value<String>(after: "l", ending: ".json")"# + "\n"))
    }

    @Test(arguments: [
        ("/files/{url}/more", ""),
        ("/files/{url}", #", {"name": "size", "in": "query", "schema": {"type": "string"}}"#),
        ("/files/{url}.json", ""),
    ])
    func `an address that anything follows is refused`(path: String, more: String) {
        let paths = #"{"\#(path)": {"get": {"parameters": [\#(Self.value("url", #"{"type": "string"}"#))\#(more)], "responses": {}}}}"#

        #expect(
            Self.refusals(paths, .init(namespace: "Shop", spelling: .init(ending: ".json"), addresses: ["url"]))
                == ["addresses url: an address is the last segment of its path, and its operation takes no query"]
        )
    }

    @Test
    func `a server that is signed for by another name states that name`() throws {
        let text = Self.text(try Shop.output(paths: #"{"/items": {"servers": [{"url": "https://a.example", "x-signing-name": "sts"}], "get": {"responses": {}}}}"#))

        #expect(text.contains(#"        HTTP.Header.Exact<HTTP.Router.Request>(.init(unchecked: "x-amz-signing-name"), .init(unchecked: "sts"))"# + "\n"))
    }

    @Test
    func `an address that is an argument is named by a text`() {
        #expect(throws: OpenAPI.Generator.Error.description(.unexpected(.bool(true), at: .init(["paths", "/items", "x-address"])))) {
            try Shop.output(paths: #"{"/items": {"get": {"x-address": true, "responses": {}}}}"#)
        }
    }

    @Test
    func `a parameter of an operation takes the place of the one its path states`() throws {
        let parameter = { (name: String, place: String, type: String) in #"{"name": "\#(name)", "in": "\#(place)", "schema": {"type": "\#(type)"}}"# }
        let shared = [parameter("size", "query", "string"), parameter("X-Size", "header", "string"), parameter("Size", "query", "string")]
        let own = [parameter("size", "query", "integer"), parameter("x-size", "header", "integer")]
        let paths = #"{"/items": {"parameters": [\#(shared.joined(separator: ", "))], "get": \#(Self.get(own[0], own[1]))}}"#
        let text = Self.text(try Shop.output(paths: paths))

        #expect(text.contains("public var size: Int64?\n"))
        #expect(text.contains("public var xSize: Int64?\n"))
        #expect(!text.contains("public var xSize: String?\n"))
        #expect(text.contains(": String?\n"))
    }

    @Test
    func `an operation without replies answers nothing`() throws {
        #expect(Self.text(try Shop.output(paths: #"{"/items": {"get": {}}}"#)).contains("func get() async throws(Shop.Failure)\n"))
    }

    @Test
    func `the media type of a version is asked for without its parameters, in the first reply of JSON`() throws {
        let content = #""content": {"application/vnd.shop.v2+json; charset=utf-8": {"schema": {"type": "string"}}}"#
        let text = Self.text(try Shop.output(paths: #"{"/items": {"get": {"responses": {"200": {"description": ""}, "201": {"description": "", \#(content)}}}}}"#))

        #expect(text.contains(#"(.accept, .init(unchecked: "application/vnd.shop.v2+json"))"#))
    }

    @Test
    func `each status of a reply has the name HTTP gives it`() throws {
        let codes = ["200", "201", "202", "203", "204", "205", "206", "207", "208", "226", "299"]
        let replies = codes.enumerated().map { index, code in
            #""\#(code)": {"description": "", "content": {"application/json": {"schema": {"type": "\#(index == 0 ? "integer" : "string")"}}}}"#
        }
        let text = Self.text(try Shop.output(paths: #"{"/items": {"get": {"responses": {\#(replies.joined(separator: ", "))}}}}"#))
        let names = ["created", "accepted", "nonAuthoritative", "noContent", "resetContent", "partialContent", "multiStatus", "alreadyReported", "imUsed", "status299"]

        #expect(text.contains("        case ok(Int64)\n" + names.map { "        case \($0)(String)\n" }.joined()))
    }

    @Test(arguments: [("", "HTTP.Acknowledged"), (#""content": {"application/json": {"schema": {"type": "string"}}}, "#, "HTTP.Operation")])
    func `a call whose success may hold a refusal reads one where it reads a reply`(content: String, conformance: String) throws {
        let text = Self.text(try Shop.output(paths: #"{"/items": {"get": {"x-refused-success": true, "responses": {"200": {\#(content)"description": ""}}}}}"#))

        #expect(text.contains("extension Shop.API.Items.Get: \(conformance) {\n"))
        #expect(text.contains("Shop.Failure.Refusal(withinSuccess: true)") == !content.isEmpty)
    }

    @Test
    func `a reply that may be null and may hold a refusal is read as an optional value`() throws {
        let schema = #"{"type": "object", "nullable": true, "properties": {"a": {"type": "string"}}}"#
        let text = Self.text(
            try Shop.output(paths: #"{"/items": {"get": {"x-refused-success": true, "responses": {"200": {"description": "", "content": {"application/json": {"schema": \#(schema)}}}}}}}"#)
        )

        #expect(text.contains(".init(HTTP.Reply.JSON(Swift.Optional<Shop.API.Items.Reply.Get>.coder), or: Shop.Failure.Refusal(withinSuccess: true))"))
    }

    @Test
    func `operations of one path are told apart by the most they ask first`() throws {
        let asked = { (name: String, place: String) in #"{"name": "\#(name)", "in": "\#(place)", "required": true, "schema": {"type": "string"}}"# }
        let paths = """
            {"/items?a=1": {"get": \(Self.get())}, "/items?a=1&b=2": {"get": \(Self.get())},
             "/box#one": {"get": \(Self.get())}, "/box#two": {"get": \(Self.get(asked("c", "query")))},
             "/bag?a=1": {"get": \(Self.get())}, "/bag?a=1#X-A=1": {"get": \(Self.get())}, "/bag?a=1&b=2": {"get": \(Self.get())},
             "/pic#one": {"get": \(Self.get())}, "/pic#two": {"get": {"responses": {"200": {"description": "", "content": {"image/png": {}}}}}}}
            """
        let output = try Shop.output(paths: paths)

        #expect(
            output.record.operations.map(\.name) == [
                "GET /items?a=1&b=2", "GET /items?a=1", "GET /bag?a=1&b=2", "GET /bag?a=1#X-A=1", "GET /bag?a=1",
                "GET /box#two", "GET /box#one", "GET /pic#two", "GET /pic#one",
            ]
        )
    }

    @Test
    func `a description that cannot be read is an error of the description`() throws {
        let error = #expect(throws: OpenAPI.Generator.Error.self) {
            try Shop.output(paths: ##"{"/items": {"get": {"parameters": [{"$ref": "#/components/parameters/None"}], "responses": {}}}}"##)
        }
        guard case .description(.unresolved(let target))? = error else {
            Issue.record("another error")
            return
        }
        #expect("\(target)" == "#/components/parameters/None")
    }

    @Test
    func `a path that cannot be read is described under its text, and is no call`() throws {
        let output = try Shop.output(paths: #"{"/items/{id": {"get": {"responses": {}}}, "/items": {"get": {"responses": {}}}}"#)

        #expect(output.described == ["GET /items/{id", "GET /items"])
        #expect(output.record.operations.map(\.name) == ["GET /items"])
    }

    @Test
    func `a description without paths has no operations`() throws {
        let text = #"{"openapi": "3.1.0", "info": {"title": "Shop", "version": "1"}, "webhooks": {}}"#
        let document = try OpenAPI.Document(try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) }))
        let output = try OpenAPI.Generator(document, profile: .init(namespace: "Shop")).output()

        #expect(output.described.isEmpty)
        #expect(output.record.operations.isEmpty)
    }

    @Test
    func `calls of other paths keep their order beside a path whose calls are told apart`() throws {
        let header = #"{"name": "X-A", "in": "header", "required": true, "schema": {"type": "string"}}"#
        let paths = #"{"/box#one": {"get": \#(Self.get())}, "/box#two": {"get": \#(Self.get())}, "/items": {"get": \#(Self.get())}, "/items/{id}": {"get": \#(Self.get(header))}}"#
        let output = try Shop.output(paths: paths)

        #expect(output.record.operations.map(\.name) == ["GET /box#one", "GET /box#two", "GET /items", "GET /items/{id}"])
    }

    @Test
    func `calls of one given name stand beside each other where their arguments differ`() throws {
        let body = #""requestBody": {"content": {"application/json": {"schema": {"type": "object", "properties": {"a": {"type": "string"}}}}}}, "#
        let paths = #"{"/items": {"get": {"responses": {}}, "post": {\#(body)"responses": {}}, "put": {"x-address": "url", "responses": {}}}}"#
        let given: OpenAPI.Map<String> = ["GET /items": "send", "POST /items": "send", "PUT /items": "send"]
        let output = try Shop.output(paths: paths, profile: .init(namespace: "Shop", operations: given))

        #expect(output.record.operations.map(\.element) == ["items.send()", "items.send(_:)", "items.send(url:)"])
        #expect(
            Self.refusals(#"{"/items": {"get": {"responses": {}}, "post": {"responses": {}}}}"#, .init(namespace: "Shop", operations: ["GET /items": "send", "POST /items": "send"]))
                == ["operations POST /items: the name is already used at its place, by GET /items"]
        )
    }

    @Test
    func `a query type gives way to the body of its own call where both end in the word`() throws {
        let query = #""parameters": [{"name": "a", "in": "query", "schema": {"type": "string"}}], "#
        let body = #""requestBody": {"content": {"application/json": {"schema": {"type": "object", "properties": {"b": {"type": "string"}}}}}}, "#
        let text = Self.text(
            try Shop.output(paths: #"{"/items": {"post": {\#(query)\#(body)"responses": {}}}}"#, profile: .init(namespace: "Shop", operations: ["POST /items": "findQuery"]))
        )

        #expect(text.contains("func findQuery(_ query: Shop.API.Items.Request.FindQuery2, _ request: Shop.API.Items.Request.FindQuery) async"))
    }

    @Test
    func `a name that @Interface gives a call that is a function is refused beside one, and free elsewhere`() throws {
        let none = #"{"responses": {}}"#
        let beside = #"{"/items/{id}/cancel": {"post": \#(none), "options": \#(none)}}"#

        #expect(
            Self.refusals(beside, .init(namespace: "Shop", operations: ["OPTIONS /items/{id}/cancel": "input"]))
                == ["operations OPTIONS /items/{id}/cancel: the name is already used at its place"]
        )
        let free = try Shop.output(paths: #"{"/items": {"get": \#(none)}}"#, profile: .init(namespace: "Shop", operations: ["GET /items": "input"]))
        #expect(free.record.operations["GET /items"] == "items.input()")
    }

    @Test(arguments: [("", "IETF.RFC.`3339`.DateTime"), (#", "x-multi-segment": true"#, "String")])
    func `a path value that may hold a slash is a text, whatever its format`(more: String, type: String) throws {
        let value = #"{"name": "at", "in": "path", "required": true, "schema": {"type": "string", "format": "date-time"}\#(more)}"#
        let text = Self.text(try Shop.output(paths: #"{"/days/{at}": {"get": \#(Self.get(value))}}"#))

        #expect(text.contains("func get(at: \(type)) async") || text.contains("func get(at: Coder::Coder.Text<\(type)>) async"))
    }

    @Test
    func `a get without a typed reply is no doubtful list`() throws {
        #expect(try Shop.output(paths: #"{"/items": {"get": {"responses": {}}}}"#).doubtful.isEmpty)
    }
}
