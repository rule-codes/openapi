import Testing

@testable import OpenAPI_Interface

@Suite struct `OpenAPI Interface Tests` {}

extension `OpenAPI Interface Tests` {

    static func output(
        paths: String,
        schemas: String = "{}",
        profile: OpenAPI.Generator.Profile = .init(namespace: "Shop"),
        record: OpenAPI.Generator.Record = .init()
    ) throws -> OpenAPI.Generator.Output {
        let text = """
            {"openapi": "3.0.3", "info": {"title": "Shop", "version": "1"},
             "paths": \(paths), "components": {"schemas": \(schemas)}}
            """
        let document = try OpenAPI.Document(try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) }))
        return try OpenAPI.Generator(document, profile: profile, record: record).output()
    }

    static func item(_ schemas: String, as media: String = "application/json") throws -> String {
        let content = ##"{"\##(media)": {"schema": {"$ref": "#/components/schemas/Item"}}}"##
        let paths = #"{"/item": {"get": {"responses": {"200": {"description": "", "content": \#(content)}}}}}"#
        return try #require(try output(paths: paths, schemas: schemas).types["Types.Item"])
    }

    static func request(
        _ schema: String,
        as media: String = "application/x-www-form-urlencoded",
        style: String? = nil,
        schemas: String = "{}"
    ) throws -> String {
        let stated = style.map { #", "x-style": "\#($0)""# } ?? ""
        let content = #"{"\#(media)": {"schema": \#(schema)\#(stated)}}"#
        let paths = #"{"/item": {"post": {"requestBody": {"required": true, "content": \#(content)}, "responses": {}}}}"#
        return try #require(try output(paths: paths, schemas: schemas).contracts["API.Item"])
    }

    static func operation(reply schema: String? = nil, _ rest: String = "") -> String {
        let content = schema.map { ", \"content\": {\"application/json\": {\"schema\": \($0)}}" } ?? ""
        return "{\(rest)\"responses\": {\"200\": {\"description\": \"\"\(content)}}}"
    }
}

extension `OpenAPI Interface Tests` {

    @Test
    func `an operation is named by its method, its path and its reply`() throws {
        let one = Self.operation(reply: #"{"type": "object", "properties": {"id": {"type": "string"}}}"#)
        let many = Self.operation(reply: #"{"type": "array", "items": {"type": "string"}}"#)
        let output = try Self.output(
            paths: """
                {"/orders": {"get": \(many), "post": \(one)},
                 "/orders/{order_id}": {"get": \(one), "put": \(one), "patch": \(one), "delete": \(Self.operation())},
                 "/orders/{order_id}/cancel": {"post": \(one)},
                 "/orders/{order_id}/items": {"get": \(many), "post": \(one)}}
                """
        )
        #expect(output.record.operations["GET /orders"] == "orders.list()")
        #expect(output.record.operations["POST /orders"] == "orders.create()")
        #expect(output.record.operations["GET /orders/{order_id}"] == "orders.get(orderId:)")
        #expect(output.record.operations["PUT /orders/{order_id}"] == "orders.replace(orderId:)")
        #expect(output.record.operations["PATCH /orders/{order_id}"] == "orders.update(orderId:)")
        #expect(output.record.operations["DELETE /orders/{order_id}"] == "orders.delete(orderId:)")
        #expect(output.record.operations["POST /orders/{order_id}/cancel"] == "orders.cancel(orderId:)")
        #expect(output.record.operations["GET /orders/{order_id}/items"] == "orders.items.list(orderId:)")
        #expect(output.gaps.isEmpty)
    }

    @Test
    func `a call the description marks as deprecated is marked so in the chain, and no other is`() throws {
        let old = Self.operation(reply: #"{"type": "string"}"#, #""deprecated": true, "#)
        let output = try Self.output(paths: #"{"/orders": {"get": \#(old), "post": \#(Self.operation())}}"#)
        let text = try #require(output.contracts["Path.Orders"])

        #expect(text.contains("@available(*, deprecated, message: \"The description marks this call as deprecated.\")\n    public func get("))
        #expect(text.ranges(of: "@available(*, deprecated").count == 1)
        #expect(Self.all(output).joined().ranges(of: "@available(*, deprecated").count == 1)
    }

    @Test
    func `a call with a text on its removal is marked with that text`() throws {
        let old = Self.operation(reply: #"{"type": "string"}"#, #""x-deprecated": "Gone on \"1 May\". Use items.", "#)
        let output = try Self.output(paths: #"{"/orders": {"get": \#(old)}}"#)

        #expect(try #require(output.contracts["Path.Orders"]).contains("@available(*, deprecated, message: \"Gone on \\\"1 May\\\". Use items.\")\n    public func get("))
    }

    @Test
    func `members of a union that pass the same test are read in turn`() throws {
        let reply = ##"{"anyOf": [{"$ref": "#/components/schemas/Full"}, {"$ref": "#/components/schemas/Short"}]}"##
        let schemas = """
            {"Full": {"type": "object", "required": ["data"], "properties": {"data": {"type": "integer"}}},
             "Short": {"type": "object", "required": ["data"], "properties": {"data": {"type": "string"}}}}
            """
        let output = try Self.output(paths: #"{"/models": {"get": \#(Self.operation(reply: reply))}}"#, schemas: schemas)
        let text = Self.all(output).joined()

        #expect(text.contains("do throws(JSON.Error) {\n                        return .full(try Shop.Full.coder.parse(json: json))\n"))
        #expect(text.contains(#"if json.isObject && Shop.has(json, ["data"]) { return .short(try Shop.Short.coder.parse(json: json)) }"#))
    }

    @Test
    func `a field a union member requires twice is tested once`() throws {
        let reply = ##"{"anyOf": [{"$ref": "#/components/schemas/Full"}, {"$ref": "#/components/schemas/Short"}]}"##
        let schemas = ##"""
            {"Base": {"type": "object", "required": ["data"], "properties": {"data": {"type": "integer"}}},
             "Full": {"allOf": [{"$ref": "#/components/schemas/Base"}, {"type": "object", "required": ["data"]}]},
             "Short": {"type": "object", "required": ["id"], "properties": {"id": {"type": "string"}}}}
            """##
        let output = try Self.output(paths: #"{"/models": {"get": \#(Self.operation(reply: reply))}}"#, schemas: schemas)

        #expect(!Self.all(output).joined().contains(#"["data", "data"]"#))
    }

    @Test
    func `a list keeps the nulls its items allow`() throws {
        let reply = #"""
            {"type": "object", "required": ["documents", "metadatas", "ids"], "properties": {
             "documents": {"type": "array", "items": {"type": ["string", "null"]}},
             "metadatas": {"type": "array", "items": {"oneOf": [{"type": "null"}, {"type": "object", "additionalProperties": {"type": "string"}}]}},
             "ids": {"type": "array", "items": {"type": "string"}}}}
            """#
        let output = try Self.output(paths: #"{"/records": {"get": \#(Self.operation(reply: reply))}}"#)
        let text = Self.all(output).joined()

        #expect(text.contains("public var documents: [String?]"))
        #expect(text.contains("public var metadatas: [[String: String]?]"))
        #expect(text.contains("public var ids: [String]\n"))
    }

    @Test
    func `the request types of a contract that is called as a function do not take the name @Interface takes`() throws {
        let post = """
            {"requestBody": {"content": {"application/json": {"schema": {"type": "object",
             "properties": {"name": {"type": "string"}}}}}}, "responses": {}}
            """
        let output = try Self.output(paths: #"{"/apps/{app_id}/users": {"post": \#(post)}, "/apps/{app_id}/users/by/{alias}": {"get": \#(Self.operation())}}"#)
        let text = Self.all(output).joined()
        #expect(output.record.operations["POST /apps/{app_id}/users"] == "apps.users.callAsFunction(appId:_:)")
        #expect(text.contains("extension Shop.API.Apps.Users.RequestValues {"))
        #expect(!text.contains("public enum Request {}"))
        #expect(text.contains("extension Shop.API.Apps.Users.Run: HTTP.Acknowledged {"))
    }

    @Test
    func `a property named by a keyword is a label without backticks and a value with them`() throws {
        let post = """
            {"requestBody": {"content": {"application/json": {"schema": {"type": "object",
             "properties": {"private": {"type": "boolean"}}}}}}, "responses": {}}
            """
        let output = try Self.output(paths: #"{"/lists": {"post": \#(post)}}"#)
        var text = ""
        for (_, file) in output.contracts { text += file }

        #expect(text.contains("public init(private: Bool? = nil)"))
        #expect(text.contains("(private: `private`)"))
        #expect(!text.contains("(`private`:"))
    }

    @Test
    func `a query list that is not exploded is joined by commas`() throws {
        let get = """
            {"parameters": [{"name": "fields", "in": "query", "explode": false,
              "schema": {"type": "array", "items": {"type": "string"}}},
             {"name": "ids", "in": "query", "schema": {"type": "array", "items": {"type": "string"}}}],
             "responses": {}}
            """
        let output = try Self.output(paths: #"{"/posts": {"get": \#(get)}}"#)
        var text = ""
        for (_, file) in output.contracts { text += file }

        #expect(text.contains("public var fields: Shop.Joined<String>?"))
        #expect(text.contains("public var ids: [String]?"))
    }

    @Test
    func `a joined list that no type holds is written beside the contracts that take it`() throws {
        let get = """
            {"parameters": [{"name": "fields", "in": "query", "explode": false,
              "schema": {"type": "array", "items": {"type": "string"}}}], "responses": {}}
            """
        let modules = try Self.output(paths: #"{"/posts": {"get": \#(get)}}"#).modules()

        #expect(modules.first?.files.contains { $0.element.contains("struct Joined") } == false)
        let joined = try #require(modules.last?.files["Joined"])
        #expect(joined.contains("public import Shop_Types\n"))
        #expect(joined.contains("public struct Joined<"))
    }

    @Test(arguments: [
        (extra: "", name: "settings.update()"),
        (extra: #", "/shop": {"patch": {"responses": {}}}"#, name: "settings.create()"),
    ])
    func `a post beside a single get updates it, unless the vendor has a method for that`(extra: String, name: String) throws {
        let one = Self.operation(reply: #"{"type": "object", "properties": {"id": {"type": "string"}}}"#)
        let output = try Self.output(paths: #"{"/settings": {"get": \#(one), "post": \#(one)}\#(extra)}"#)
        #expect(output.record.operations["POST /settings"] == name)
    }

    @Test
    func `a path outside the root is taken under all its words where the profile names it`() throws {
        let one = Self.operation(reply: #"{"type": "string"}"#)
        let output = try Self.output(
            paths: #"{"/v2/orders/{id}": {"get": \#(one)}, "/v1/orders/{id}": {"get": \#(one)}, "/v3/orders": {"get": \#(one)}}"#,
            profile: .init(
                namespace: "Shop",
                root: try #require(OpenAPI.Path("/v2")),
                outside: [try #require(OpenAPI.Path("/v1"))],
                steps: ["/v2/orders/{id}": "order", "/v1/orders/{id}": "former"]
            )
        )
        #expect(output.record.operations.names == ["GET /v2/orders/{id}", "GET /v1/orders/{id}"])
        #expect(output.record.calls["GET /v2/orders/{id}"] == "order(_:).get")
        #expect(output.record.calls["GET /v1/orders/{id}"] == "v1.former(_:).get")
    }

    @Test
    func `a contract holds its operations with their routes, below the root of the profile`() throws {
        let output = try Self.output(
            paths: #"{"/v1/orders/{id}": {"get": \#(Self.operation(reply: #"{"type": "string"}"#))}, "/v2/orders": {"get": {}}}"#,
            profile: .init(namespace: "Shop", root: try #require(OpenAPI.Path("/v1")))
        )
        #expect(output.record.operations.names == ["GET /v1/orders/{id}"])
        let text = try #require(output.contracts["API.Orders"])
        #expect(
            text.hasSuffix(
                """
                extension Shop.API {
                    @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
                    public struct Orders: Orders.Interface, Sendable {
                        public protocol Interface {
                            func get(id: String) async throws(Shop.Failure) -> String
                        }
                    }
                }

                extension Shop.API.Orders: HTTP.Interface {}

                extension Shop.API.Orders.Get: HTTP.Operation {
                    @HTTP.Route<Input>.Builder
                    public static var route: HTTP.Route<Input> {
                        .get
                        "v1/orders"
                        \\.id
                    }
                }

                """
            )
        )
    }

    @Test
    func `a step of the chain is named by its parameter, or is the call of its word`() throws {
        let get = Self.operation()
        let output = try Self.output(paths: #"{"/orders/{order_id}": {"get": \#(get)}, "/items/{id}": {"get": \#(get)}}"#)
        let order = try #require(output.contracts["Path.Order"])
        #expect(order.contains("public func order(_ orderId: String) -> Shop.Path.Order {"))
        let items = try #require(output.contracts["Path.Items.Item"])
        #expect(items.contains("public func callAsFunction(_ id: String) -> Shop.Path.Items.Item {"))
        #expect(items.contains("{ try await self.contract.items.get(id: self.id) }"))
    }

    @Test
    func `each call of the chain is one call on the contract it stores, which is what its allocations are held to`() throws {
        let headers = #""headers": {"X-Next": {"schema": {"type": "string"}}}"#
        let content = #""content": {"application/json": {"schema": {"type": "string"}}}"#
        let query = #"{"name": "limit", "in": "query", "schema": {"type": "integer"}}"#
        let output = try Self.output(
            paths: """
                {"/orders/{order_id}": {
                  "get": {"parameters": [\(query)], "responses": {"200": {"description": "", \(headers), \(content)}}},
                  "put": {"responses": {"200": {"description": "", \(headers)}}},
                  "delete": \(Self.operation())}}
                """
        )
        #expect(
            output.contracts["Path.Order"] == """
                public import HTTP
                public import HTTP_Router_Reply

                extension Shop.Path {
                    public struct Order: Sendable {
                        package let contract: Shop.API
                        package let orderId: String
                    }
                }

                extension Shop.Path {
                    public func order(_ orderId: String) -> Shop.Path.Order { .init(contract: contract, orderId: orderId) }
                }

                extension Shop.Path.Order {
                    public func get(limit: Int64? = nil) async throws(Shop.Failure) -> String { try await self.contract.orders.get(orderId: self.orderId, Shop.API.Orders.Request.GetQuery(limit: limit)).body }

                    public func replace() async throws(Shop.Failure) { _ = try await self.contract.orders.replace(orderId: self.orderId) }

                    public func delete() async throws(Shop.Failure) { try await self.contract.orders.delete(orderId: self.orderId) }

                    public func getReply(limit: Int64? = nil) async throws(Shop.Failure) -> HTTP.Reply.Message<Shop.API.Orders.Reply.GetHeaders, String> { try await self.contract.orders.get(orderId: self.orderId, Shop.API.Orders.Request.GetQuery(limit: limit)) }

                    public func replaceReply() async throws(Shop.Failure) -> HTTP.Reply.Message<Shop.API.Orders.Reply.ReplaceHeaders, HTTP.Reply.Nothing> { try await self.contract.orders.replace(orderId: self.orderId) }
                }

                """
        )
    }

    @Test(arguments: [(properties: 32, isLarge: false), (properties: 33, isLarge: true)])
    func `a request that stores more than 64 words has an initializer that is not inlined into the chain call that sends it`(
        properties: Int,
        isLarge: Bool
    ) throws {
        let fields = (1...properties).map { #""field\#($0)": {"type": "string"}"# }.joined(separator: ", ")
        let body = #"{"content": {"application/json": {"schema": {"type": "object", "properties": {\#(fields)}}}}}"#
        let output = try Self.output(paths: #"{"/orders": {"post": {"requestBody": \#(body), "responses": {"200": {"description": ""}}}}}"#)
        let orders = try #require(output.contracts["Path.Orders"])
        #expect(orders.contains("self.contract.orders.create(Shop.API.Orders.Request.Create(field1: field1, "))
        let contracts = try #require(output.contracts["API.Orders"])
        #expect(contracts.contains("        @inline(never)\n        public init(field1: String? = nil, ") == isLarge)
    }
}

extension `OpenAPI Interface Tests` {

    @Test(arguments: [
        (style: "", attribute: "@Form(keys: .snake, arrays: .repeated)"),
        (style: #", "style": "deepObject""#, attribute: "@Form(keys: .snake)"),
    ])
    func `a query writes its lists as the description says`(style: String, attribute: String) throws {
        let parameter = #"{"name": "tag", "in": "query", "schema": {"type": "array", "items": {"type": "string"}}\#(style)}"#
        let output = try Self.output(paths: #"{"/orders": {"get": \#(Self.operation(#""parameters": [\#(parameter)], "#))}}"#)
        let text = try #require(output.contracts["API.Orders"])
        #expect(text.contains("    \(attribute)\n    public struct GetQuery: Hashable, Sendable, Form.Coded {\n        public var tag: [String]?\n"))
    }

    @Test
    func `a get whose reply wraps a list beside a cursor is a name to look at until it is recorded`() throws {
        let wrapped = #"{"type": "object", "properties": {"vectors": {"type": "array", "items": {"type": "string"}}, "next_cursor": {"type": "string"}}}"#
        let plain = #"{"type": "object", "properties": {"tags": {"type": "array", "items": {"type": "string"}}, "account": {"type": "string"}}}"#
        let paths = """
            {"/vectors": {"get": \(Self.operation(reply: wrapped))}, "/orders": {"get": \(Self.operation(reply: plain))},
             "/said": {"get": \(Self.operation(reply: wrapped, #""x-lists": false, "#))}}
            """
        let output = try Self.output(paths: paths)
        #expect(output.doubtful == ["GET /vectors"])
        #expect(output.record.operations["GET /vectors"] == "vectors.get()")
        #expect(try Self.output(paths: paths, record: output.record).doubtful.isEmpty)
    }

    @Test
    func `a taken operation name is refused with the operation that holds it`() throws {
        let error = #expect(throws: OpenAPI.Generator.Error.self) {
            try Self.output(
                paths: #"{"/orders": {"get": \#(Self.operation()), "post": \#(Self.operation())}}"#,
                profile: .init(namespace: "Shop", operations: ["POST /orders": "get"])
            )
        }
        guard case .profile(let refusals)? = error else {
            Issue.record("the profile was not refused")
            return
        }
        #expect(refusals.map(\.holder) == ["GET /orders"])
        #expect(refusals.map(String.init(describing:)) == ["operations POST /orders: the name is already used at its place, by GET /orders"])
    }

    @Test
    func `a body or a reply without a model is named as a gap`() throws {
        let output = try Self.output(
            paths: """
                {"/files": {"post": {"requestBody": {"content": {"application/xml": {}}},
                                     "responses": {"200": {"description": "", "content": {"application/xml": {}}}}}}}
                """
        )
        #expect(output.gaps.map(\.operation) == ["POST /files", "POST /files"])
        #expect(output.gaps.map(\.kind) == [.body("application/xml"), .reply("application/xml")])
    }

    @Test(arguments: [
        (media: "text/html", type: "String", coder: "HTTP.Reply.Text"),
        (media: "application/pdf", type: "[Byte]", coder: "HTTP.Reply.Octets"),
        (media: "application/octocat-stream", type: "[Byte]", coder: "HTTP.Reply.Octets"),
    ])
    func `a reply that is text or a file is read as it is`(media: String, type: String, coder: String) throws {
        let operation = #"{"responses": {"200": {"description": "", "content": {"\#(media)": {}}}}}"#
        let output = try Self.output(paths: #"{"/orders": {"get": \#(operation)}}"#)
        let text = try #require(output.contracts["API.Orders"])
        #expect(output.gaps.isEmpty)
        #expect(text.contains("func get() async throws(Shop.Failure) -> \(type)\n"))
        #expect(text.contains("public static var reply: HTTP.Reply.Answer<\(coder), Shop.Failure.Refusal> {"))
        #expect(text.contains("public import HTTP_Router_Reply\n"))
    }

    @Test
    func `a reply of another media type is bytes, asked for by that type`() throws {
        let operation = #"{"responses": {"200": {"description": "", "content": {"application/vnd.ipld.car": {}}}}}"#
        let output = try Self.output(paths: #"{"/orders": {"get": \#(operation)}}"#)
        let text = try #require(output.contracts["API.Orders"])
        #expect(output.gaps.isEmpty)
        #expect(text.contains("func get() async throws(Shop.Failure) -> [Byte]\n"))
        #expect(
            text.contains(
                #"        HTTP.Header.Exact<HTTP.Router.Request>(.accept, .init(unchecked: "application/vnd.ipld.car"))"#
            )
        )
        #expect(text.contains(#".init(HTTP.Reply.Octets(type: "application", subtype: "vnd.ipld.car"), or:"#))
    }

    @Test(arguments: ["application/xml", "text/xml", "image/svg+xml"])
    func `a body and a reply in XML are named as gaps, since bytes would hide their structure`(media: String) throws {
        let body = #"{"requestBody": {"content": {"\#(media)": {}}}, "responses": {"200": {"description": "", "content": {"\#(media)": {}}}}}"#
        let output = try Self.output(paths: #"{"/orders": {"post": \#(body)}}"#)
        #expect(output.gaps.map(\.kind) == [.body(media), .reply(media)])
    }

    @Test(arguments: [
        (media: "text/plain", type: "String", coder: "HTTP.Body.Coded(HTTP.Body.Text())"),
        (media: "application/octet-stream", type: "[Byte]", coder: "HTTP.Body.Coded(HTTP.Body.Octets())"),
        (media: "application/x-tar", type: "[Byte]", coder: #"HTTP.Body.Coded(HTTP.Body.Octets(type: "application", subtype: "x-tar"))"#),
        (
            media: "video/mp4",
            type: "[Byte]",
            coder: #"HTTP.Body.Coded(HTTP.Body.Octets(type: "video", subtype: "mp4"))"#
        ),
    ])
    func `a body that is text or a file is sent as it is`(media: String, type: String, coder: String) throws {
        let operation = #"{"requestBody": {"content": {"\#(media)": {"schema": {"type": "string"}}}}, "responses": {}}"#
        let output = try Self.output(paths: #"{"/orders": {"post": \#(operation)}}"#)
        let text = try #require(output.contracts["API.Orders"])
        #expect(output.gaps.isEmpty)
        #expect(text.contains("func create(_ request: \(type)) async throws(Shop.Failure)\n"))
        #expect(text.contains("        \(coder)\n"))
    }

    @Test(arguments: [
        (media: "application/x-ndjson", coder: "HTTP.Body.lines(String.self)"),
        (media: "application/jsonl", coder: #"HTTP.Body.lines(String.self, type: "application", subtype: "jsonl")"#),
    ])
    func `a body of lines of JSON is written a value to a line`(media: String, coder: String) throws {
        let operation = #"{"requestBody": {"content": {"\#(media)": {"schema": {"type": "array", "items": {"type": "string"}}}}}, "responses": {}}"#
        let output = try Self.output(paths: #"{"/orders": {"post": \#(operation)}}"#)
        let text = try #require(output.contracts["API.Orders"])
        #expect(output.gaps.isEmpty)
        #expect(text.contains("func create(_ request: [String]) async throws(Shop.Failure)\n"))
        #expect(text.contains("        \(coder)\n"))
    }

    @Test
    func `two calls of one area that are functions are routed by the names @Interface gives their labels`() throws {
        let both = ##"""
            {"get": {"parameters": [{"name": "id", "in": "path", "required": true, "schema": {"type": "string"}}], "responses": {}},
             "post": {"parameters": [{"name": "id", "in": "path", "required": true, "schema": {"type": "string"}}], "responses": {}}}
            """##
        let profile = OpenAPI.Generator.Profile(
            namespace: "Shop",
            operations: ["POST /_orders/_preview": "callAsFunction", "POST /_orders/{id}/_preview": "callAsFunction"]
        )
        let output = try Self.output(
            paths: #"{"/_orders/_preview": {"get": {"responses": {}}, "post": {"responses": {}}}, "/_orders/{id}/_preview": \#(both)}"#,
            profile: profile
        )
        let text = Self.all(output).joined()

        #expect(text.ranges(of: ".Preview.Run: HTTP.Acknowledged").count == 1, "\(text.split(separator: "\n").filter { $0.contains("HTTP.Ack") })")
        #expect(text.ranges(of: ".Preview.Id: HTTP.Acknowledged").count == 1)
    }

    @Test
    func `a head, an options and a trace are named by their method, beside a get on one path`() throws {
        let one = Self.operation(reply: #"{"type": "object", "properties": {"id": {"type": "string"}}}"#)
        let text = #"{"responses": {"200": {"description": "", "content": {"text/plain": {"schema": {"type": "string"}}}}}}"#
        let output = try Self.output(
            paths: """
                {"/ping": {"get": \(text), "head": \(text), "options": \(text), "trace": \(text)},
                 "/blobs/{digest}": {"head": \(Self.operation()), "post": \(one)}}
                """
        )
        #expect(output.record.operations["GET /ping"] == "ping.get()")
        #expect(output.record.operations["HEAD /ping"] == "ping.head()")
        #expect(output.record.operations["OPTIONS /ping"] == "ping.options()")
        #expect(output.record.operations["TRACE /ping"] == "ping.trace()")
        #expect(output.record.operations["HEAD /blobs/{digest}"] == "blobs.head(digest:)")
        #expect(output.record.operations["POST /blobs/{digest}"] == "blobs.update(digest:)")
        let contract = try #require(output.contracts["API.Ping"])
        #expect(contract.contains("func head() async throws(Shop.Failure)\n"))
        #expect(contract.contains("extension Shop.API.Ping.Head: HTTP.Acknowledged {"))
        #expect(contract.contains("        .head\n"))
        #expect(output.gaps.isEmpty)
    }

    @Test
    func `a query is named by its method, takes a body, and imports the document that gives the method`() throws {
        let body = #"{"required": true, "content": {"text/plain": {"schema": {"type": "string"}}}}"#
        let query = #"{"requestBody": \#(body), "responses": {}}"#
        let output = try Self.output(paths: #"{"/orders": {"query": \#(query), "post": \#(Self.operation())}}"#)
        #expect(output.record.operations["QUERY /orders"] == "orders.query(_:)")
        #expect(output.record.operations["POST /orders"] == "orders.create()")
        let contract = try #require(output.contracts["API.Orders"])
        #expect(contract.contains("func query(_ request: String) async throws(Shop.Failure)\n"))
        #expect(contract.contains("        .query\n"))
        #expect(contract.contains("import IETF_RFC_10008\n"))
        #expect(output.gaps.isEmpty)
    }

    @Test
    func `an action stays one beside a head, as the call of the interface of its word`() throws {
        let output = try Self.output(
            paths: """
                {"/orders/{order_id}/cancel": {"post": \(Self.operation()), "options": \(Self.operation())}}
                """
        )
        #expect(output.record.operations["POST /orders/{order_id}/cancel"] == "orders.cancel.callAsFunction(orderId:)")
        #expect(output.record.operations["OPTIONS /orders/{order_id}/cancel"] == "orders.cancel.options(orderId:)")
    }

    @Test
    func `a multipart body is one value of its fields and files`() throws {
        let schema = """
            {"type": "object", "required": ["file", "purpose"], "properties": {
             "file": {"type": "string", "format": "binary"}, "purpose": {"type": "string"},
             "expand": {"type": "array", "items": {"type": "string"}}}}
            """
        let operation = #"{"requestBody": {"content": {"multipart/form-data": {"schema": \#(schema)}}}, "responses": {}}"#
        let output = try Self.output(paths: #"{"/files": {"post": \#(operation)}}"#)
        let text = try #require(output.contracts["API.Files"])
        #expect(output.gaps.isEmpty)
        #expect(text.contains("public struct Create: Hashable, Sendable, HTTP.Body.Multipart.Upload {"))
        #expect(text.contains("public init(file: HTTP.Body.Multipart.File, purpose: String, expand: [String]? = nil) {"))
        #expect(text.contains("guard let file = files[\"file\"]?.first else { return nil }"))
        #expect(text.contains("self.init(file: file, purpose: values.purpose, expand: values.expand)"))
        #expect(text.contains("public struct Values: Hashable, Sendable, Form.Coded {"))
        #expect(text.contains("HTTP.Body.multipart(Shop.API.Files.Request.Create.self)"))
        #expect(text.contains("public import HTTP_Router_Multipart\n"))
    }

    @Test
    func `a file or null is a file, and a list of files or null a list of files`() throws {
        let binary = #"{"type": "string", "format": "binary"}"#
        let schema = #"""
            {"type": "object", "properties": {"file": {"anyOf": [\#(binary), {"type": "null"}]},
             "attachment": {"anyOf": [{"type": "array", "items": \#(binary)}, {"type": "null"}]}}}
            """#
        let operation = #"{"requestBody": {"content": {"multipart/form-data": {"schema": \#(schema)}}}, "responses": {}}"#
        let output = try Self.output(paths: #"{"/files": {"post": \#(operation)}}"#)
        let text = try #require(output.contracts["API.Files"])
        #expect(output.gaps.isEmpty)
        #expect(text.contains("public var file: HTTP.Body.Multipart.File?"))
        #expect(text.contains("public var attachment: [HTTP.Body.Multipart.File]"))
    }

    @Test
    func `a multipart body carries a list of files`() throws {
        let schema = #"{"type": "object", "properties": {"attachment": {"type": "array", "items": {"type": "string", "format": "binary"}}}}"#
        let operation = #"{"requestBody": {"content": {"multipart/form-data": {"schema": \#(schema)}}}, "responses": {}}"#
        let output = try Self.output(paths: #"{"/files": {"post": \#(operation)}}"#)
        let text = try #require(output.contracts["API.Files"])
        #expect(output.gaps.isEmpty)
        #expect(text.contains("public init(attachment: [HTTP.Body.Multipart.File] = []) {"))
        #expect(text.contains("self.init(attachment: files[\"attachment\"] ?? [])"))
        #expect(text.contains("if !attachment.isEmpty { parts[\"attachment\"] = attachment }"))
    }

    @Test
    func `the files of a multipart body take the name the profile gives them`() throws {
        let schema = #"{"type": "object", "properties": {"files": {"type": "array", "items": {"type": "string", "format": "binary"}}, "note": {"type": "string"}}}"#
        let operation = #"{"requestBody": {"content": {"multipart/form-data": {"schema": \#(schema)}}}, "responses": {}}"#
        let output = try Self.output(paths: #"{"/files": {"post": \#(operation)}}"#, profile: .init(namespace: "Shop", properties: ["files": "pages"]))
        let text = try #require(output.contracts["API.Files"])
        #expect(text.contains("public init(pages: [HTTP.Body.Multipart.File] = [], note: String? = nil)"))
        #expect(text.contains(#"parts["files"] = pages"#))
    }

    @Test
    func `a multipart body without a file returns its empty parts directly`() throws {
        let schema = #"{"type": "object", "properties": {"purpose": {"type": "string"}}}"#
        let operation = #"{"requestBody": {"content": {"multipart/form-data": {"schema": \#(schema)}}}, "responses": {}}"#
        let output = try Self.output(paths: #"{"/files": {"post": \#(operation)}}"#)
        let text = try #require(output.contracts["API.Files"])
        #expect(text.contains("public var files: [String: [HTTP.Body.Multipart.File]] {\n        [:]\n    }\n"))
    }

    @Test
    func `a property with a prefix is a dictionary of the fields under it`() throws {
        let schema = """
            {"type": "object", "properties": {"subject": {"type": "string"},
             "headers": {"type": "object", "additionalProperties": {"type": "string"}, "x-prefix": "h:"}}}
            """
        let operation = #"{"requestBody": {"content": {"multipart/form-data": {"schema": \#(schema)}}}, "responses": {}}"#
        let output = try Self.output(paths: #"{"/mail": {"post": \#(operation)}}"#)
        let text = try #require(output.contracts["API.Mail"])
        #expect(text.contains("@Prefixed(\"h:\")\n"))
        #expect(text.contains("public var headers: [String: String]\n"))
        #expect(text.contains("headers: [String: String] = [:]"))
    }

    @Test
    func `the types of a request are held beside a path word that is named request`() throws {
        let body = #"{"requestBody": {"content": {"application/json": {"schema": {"type": "object", "properties": {"id": {"type": "string"}}}}}}, "responses": {}}"#
        let output = try Self.output(paths: #"{"/ips": {"post": \#(body)}, "/ips/request": {"post": \#(Self.operation())}}"#)
        let text = try #require(output.contracts["API.Ips"])
        #expect(text.contains("public enum RequestValues {}"))
        #expect(text.contains("HTTP.Body.json(Shop.API.Ips.RequestValues."))
    }

    @Test
    func `a file's declarations are packed together, so that no packed file imports a macro it does not use`() throws {
        let order = #"{"type": "object", "properties": {"state": {"type": "string", "enum": ["open", "paid"]}}}"#
        let output = try Self.output(paths: "{}", schemas: #"{"order": \#(order)}"#)
        let types = try #require(output.modules(files: 600, types: 1_000_000, contracts: 1_000_000).first)

        for (_, text) in types.files {
            #expect(!text.contains("import JSON_Macros") || text.contains("@Coded("))
        }
    }

    @Test
    func `a type whose name ends in the namespace is not read as a shorter type`() {
        let text = String(repeating: " ", count: 100)
        let layers = OpenAPI.Generator.Output.Layers(["Types.Apple": text, "Types.Tool": text, "Types.ToolShop": text], of: "Shop", within: 1)

        #expect(layers.used(in: "try Shop.ToolShop.coder.parse(json: json)") == [0, layers.layer("ToolShop")])
        #expect(layers.layer("Tool") != 0 && layers.layer("Tool") != layers.layer("ToolShop"))
    }

    @Test
    func `where another package declares the namespace, a types layer imports only what it uses`() throws {
        let text = ##"{"type": "object", "properties": {"text": {"type": "string"}}}"##
        let order = ##"{"type": "object", "properties": {"buyer": {"$ref": "#/components/schemas/buyer"}}}"##
        let output = try Self.output(
            paths:
                ##"{"/orders": {"get": \##(Self.operation(reply: ##"{"$ref": "#/components/schemas/order"}"##))}, "/notes": {"get": \##(Self.operation(reply: ##"{"$ref": "#/components/schemas/note"}"##))}}"##,
            schemas: ##"{"order": \##(order), "buyer": \##(text), "note": \##(text)}"##,
            profile: .init(namespace: "Shop", outer: "Shop Publications")
        )
        let modules = output.modules(files: 600, types: 1, contracts: 1_000_000)
        let layers = modules.filter { $0.name.hasPrefix("Shop Types") }
        #expect(layers.map(\.name) == ["Shop Types 1", "Shop Types 2", "Shop Types"])
        let imports = layers.map { module in
            module.files.filter { $0.name != "Exports" }.flatMap { $0.element.split(separator: "\n").filter { $0.hasPrefix("public import Shop") } }
        }
        #expect(imports[0] == ["public import Shop_Publications"])
        #expect(imports[1] == ["public import Shop_Publications"])
        #expect(imports[2] == ["public import Shop_Publications", "public import Shop_Types_1"])
        #expect(layers.first?.files["Exports"]?.contains("@_exported public import Shop_Publications\n") == true)
        let holder = try #require(modules.last?.files["Contracts"])
        #expect(holder.contains("public import Shop_Publications\n"))
        #expect(!holder.contains("import Shop_Types"))
    }

    @Test
    func `the import of a namespace's own module stands in the order of the others`() throws {
        let place = ##"{"oneOf": [{"type": "string"}, {"type": "integer"}]}"##
        let order = ##"{"type": "object", "properties": {"place": \##(place)}}"##
        let output = try Self.output(
            paths: ##"{"/orders": {"get": \##(Self.operation(reply: ##"{"$ref": "#/components/schemas/order"}"##))}}"##,
            schemas: ##"{"order": \##(order)}"##,
            profile: .init(namespace: "Shop", outer: "Shop Publications")
        )
        let support = try #require(output.modules().first?.files["Support"])
        let imports = support.split(separator: "\n").filter { $0.hasPrefix("public import ") }
        #expect(imports.count > 1)
        #expect(imports == imports.sorted())
    }

    @Test
    func `a property whose type stores more than 256 words is stored indirectly`() throws {
        let object = { (count: Int) in
            let fields = (0..<count).map { #""field\#($0)": {"type": "string"}"# }.joined(separator: ", ")
            return #"{"type": "object", "properties": {\#(fields)}}"#
        }
        let output = try Self.output(
            paths: ##"{"/orders": {"get": \##(Self.operation(reply: ##"{"$ref": "#/components/schemas/order"}"##))}}"##,
            schemas: ##"""
                {"order": {"type": "object", "properties": {
                    "narrow": {"$ref": "#/components/schemas/narrow"}, "wide": {"$ref": "#/components/schemas/wide"},
                    "own": \##(object(129)), "wides": {"type": "array", "items": {"$ref": "#/components/schemas/wide"}},
                    "holder": {"$ref": "#/components/schemas/holder"}}},
                 "holder": {"type": "object", "properties": {"wide": {"$ref": "#/components/schemas/wide"}}},
                 "narrow": \##(object(128)), "wide": \##(object(129))}
                """##
        )
        let order = try #require(output.types["Types.Order"])
        #expect(order.contains("public var narrow: Shop.Narrow?\n"))
        #expect(order.contains("public var wide: Shop.Indirect<Shop.Wide>?\n"))
        #expect(order.contains("public var own: Shop.Indirect<Shop.Order.Own>?\n"))
        #expect(order.contains("public var wides: [Shop.Wide]?\n"))
        #expect(order.contains("public var holder: Shop.Holder?\n"))
        #expect(output.types["Types.Holder"]?.contains("public var wide: Shop.Indirect<Shop.Wide>?\n") == true)
        #expect(output.record.types.names == ["order", "narrow", "wide", "holder"])
    }

    @Test
    func `only the property that closes a loop of types is stored indirectly`() throws {
        let output = try Self.output(
            paths: ##"{"/orders": {"get": \##(Self.operation(reply: ##"{"$ref": "#/components/schemas/order"}"##))}}"##,
            schemas: ##"""
                {"order": {"type": "object", "properties": {"buyer": {"$ref": "#/components/schemas/buyer"}}},
                 "buyer": {"type": "object", "properties": {"last": {"$ref": "#/components/schemas/order"}}}}
                """##
        )
        #expect(output.record.types.names == ["order", "buyer"])
        #expect(output.types["Types.Order"]?.contains("public var buyer: Shop.Buyer?\n") == true)
        #expect(output.types["Types.Buyer"]?.contains("public var last: Shop.Indirect<Shop.Order>?\n") == true)
    }

    @Test
    func `a reply keeps a value the description does not name, and a request has no such case`() throws {
        let state = #"{"type": "object", "properties": {"state": {"type": "string", "enum": ["open", "in"]}}}"#
        let query = #""parameters": [{"name": "state", "in": "query", "schema": {"type": "string", "enum": ["open", "in"]}}], "#
        let output = try Self.output(paths: #"{"/orders": {"get": \#(Self.operation(reply: state, query))}}"#)
        let text = try #require(output.contracts["API.Orders"])
        #expect(
            text.contains(
                "    public enum State: String, Hashable, Sendable, Form.Coded, CustomStringConvertible {\n        case open\n        case `in`\n    }\n"
            )
        )
        #expect(text.contains("        case open\n        case `in`\n        case other(String)\n"))
    }
}

extension `OpenAPI Interface Tests` {

    @Test(arguments: [
        (url: "https://api.shop.example/v1", route: "v1/orders"),
        (url: "https://api.shop.example/client/v4/", route: "client/v4/orders"),
        (url: "https://api.shop.example/", route: "orders"),
        (url: "https://api.shop.example/{region}", route: "orders"),
        (url: "/api", route: "api/orders"),
    ])
    func `a route starts with the path of the server, and coverage reads it so`(url: String, route: String) throws {
        let text = """
            {"openapi": "3.0.3", "info": {"title": "Shop", "version": "1"}, "servers": [{"url": "\(url)"}],
             "paths": {"/orders": {"get": \(Self.operation(reply: #"{"type": "string"}"#))}}}
            """
        let document = try OpenAPI.Document(try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) }))
        let output = try OpenAPI.Generator(document, profile: .init(namespace: "Shop")).output()
        #expect(output.contracts["API.Orders"]?.contains("\"\(route)\"") == true)
        #expect(OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element)).isComplete)
    }

    @Test(arguments: [
        (path: "/orders/", literal: #""orders""#),
        (path: "/orders/{id}/", literal: #"\.id"#),
        (path: "/orders/{id}/lines/", literal: #""lines""#),
    ])
    func `a path that ends in a slash keeps it, and coverage reads it so`(path: String, literal: String) throws {
        let parameter = path.contains("{") ? #""parameters": [{"name": "id", "in": "path", "required": true, "schema": {"type": "string"}}], "# : ""
        let output = try Self.output(paths: #"{"\#(path)": {"get": \#(Self.operation(reply: #"{"type": "string"}"#, parameter))}}"#)
        #expect(output.gaps.isEmpty)
        let written = output.contracts.map(\.element).joined()
        #expect(written.contains("\(literal)\n        HTTP.Segment(\"\")\n"))
        #expect(OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element)).isComplete)
    }

    @Test
    func `a fixed value an object may leave out does not tell a member of a union apart`() throws {
        let reply = ##"{"anyOf": [{"$ref": "#/components/schemas/Paid"}, {"$ref": "#/components/schemas/Open"}]}"##
        let output = try Self.output(
            paths: #"{"/orders": {"get": \#(Self.operation(reply: reply))}}"#,
            schemas: #"""
                {"Paid": {"type": "object", "required": ["state"],
                          "properties": {"state": {"type": "string", "const": "paid"}, "test": {"type": "boolean", "const": true}}},
                 "Open": {"type": "object", "required": ["state"], "properties": {"state": {"type": "string", "const": "open"}}}}
                """#
        )
        let text = try #require(output.contracts["API.Orders"])
        #expect(text.contains(#"json["state"] == .string("paid")"#))
        #expect(!text.contains(#"json["test"]"#))
    }

    @Test
    func `a file imports what it uses, public only where its public interface needs it`() throws {
        let order = ##"{"$ref": "#/components/schemas/order"}"##
        let names = #"{"type": "array", "items": {"type": "string"}}"#
        let body = #"{"requestBody": {"content": {"application/json": {"schema": {"type": "array", "items": {"type": "string"}}}}},"#
        let output = try Self.output(
            paths: #"{"/notes": {"post": \#(body) "responses": {}}}, "/orders": {"get": \#(Self.operation(reply: order))}, "/names": {"get": \#(Self.operation(reply: names))}}"#,
            schemas: #"{"order": {"type": "object", "properties": {"id": {"type": "string"}}}}"#
        )
        func imports(_ name: String) throws -> [String] {
            try #require(output.types[name] ?? output.contracts[name]).split(separator: "\n").map(String.init).filter { $0.contains("import ") }
        }
        let contract = ["public import HTTP", "public import HTTP_Router_Interface"]
        let rest = ["import IETF_RFC_9110", "public import Interface"]
        #expect(try imports("Types.Order") == ["public import JSON", "public import JSON_Macros"])
        #expect(try imports("Path").isEmpty)
        #expect(try imports("API.Notes") == contract + ["import HTTP_Router_JSON"] + rest + ["import JSON"])
        #expect(try imports("API.Orders") == contract + ["public import HTTP_Router_JSON"] + rest + ["import JSON"])
        #expect(try imports("API.Names") == contract + ["public import HTTP_Router_JSON"] + rest + ["public import JSON"])
    }
}

extension `OpenAPI Interface Tests` {

    @Test(arguments: [
        (additional: #"{"type": "string"}"#, type: "String"),
        (additional: "true", type: "JSON"),
    ])
    func `a type keeps the keys its description allows beside the named ones`(additional: String, type: String) throws {
        let schema = #"{"type": "object", "properties": {"issues": {"type": "string"}}, "additionalProperties": \#(additional)}"#
        let output = try Self.output(
            paths: ##"{"/permissions": {"get": \##(Self.operation(reply: ##"{"$ref": "#/components/schemas/permissions"}"##))}}"##,
            schemas: #"{"permissions": \#(schema)}"#
        )
        let text = try #require(output.types["Types.Permissions"])
        #expect(text.contains("        public var issues: String?\n        @Rest\n        public var additional: [String: \(type)]\n"))
        #expect(text.contains("public init(issues: String? = nil, additional: [String: \(type)] = [:]) {"))
    }

    @Test
    func `a type whose description allows no other keys has no member for them`() throws {
        let schema = #"{"type": "object", "properties": {"id": {"type": "string"}}, "additionalProperties": false}"#
        let output = try Self.output(
            paths: ##"{"/orders": {"get": \##(Self.operation(reply: ##"{"$ref": "#/components/schemas/order"}"##))}}"##,
            schemas: #"{"order": \#(schema)}"#
        )
        #expect(output.types["Types.Order"]?.contains("@Rest") == false)
    }
}

extension `OpenAPI Interface Tests` {

    @Test
    func `a path item is placed where its x-place names it, and keeps its own address`() throws {
        let get = Self.operation()
        let output = try Self.output(
            paths: #"{"/upload/v1/orders": {"x-place": "/v1/orders/upload", "post": \#(get)}}"#,
            profile: .init(namespace: "Shop", root: try #require(OpenAPI.Path("/v1")))
        )
        #expect(output.record.operations["POST /upload/v1/orders"] == "orders.upload.create()")
        #expect(try #require(output.contracts["API.Orders.Upload"]).contains(#""upload/v1/orders""#))
    }
}

extension `OpenAPI Interface Tests` {

    @Test
    func `a type named Body keeps its name, as the macro names it in full where the coder has a Body`() throws {
        let one = Self.operation(reply: ##"{"$ref": "#/components/schemas/Body"}"##)
        let output = try Self.output(
            paths: #"{"/mail": {"get": \#(one)}}"#,
            schemas: #"{"Body": {"type": "object", "properties": {"text": {"type": "string"}}}}"#
        )
        #expect(output.record.types["Body"] == "Body")
    }

    @Test
    func `a file that renames a key imports the macro that renames it`() throws {
        let one = Self.operation(reply: ##"{"$ref": "#/components/schemas/Order"}"##)
        let output = try Self.output(
            paths: #"{"/orders": {"get": \#(one)}}"#,
            schemas: #"{"Order": {"type": "object", "properties": {"paymentID": {"type": "string"}}}}"#
        )
        let text = try #require(output.types["Types.Order"])
        #expect(text.contains("@Named("))
        #expect(text.contains("import Coder_Macros\n"))
    }
}

extension `OpenAPI Interface Tests` {

    @Test
    func `an operation with a server of its own is sent to that server's origin`() throws {
        let own = #""servers": [{"url": "https://files.shop.example/"}], "#
        let same = #""servers": [{"url": "https://api.shop.example/v2"}], "#
        let text = """
            {"openapi": "3.0.3", "info": {"title": "Shop", "version": "1"},
             "servers": [{"url": "https://api.shop.example/v1"}],
             "paths": {"/files": {"get": \(Self.operation()), "post": \(Self.operation(own))},
                       "/quotes": {"servers": [{"url": "https://files.shop.example"}], "get": \(Self.operation())},
                       "/notes": {"get": \(Self.operation(same))}}}
            """
        let document = try OpenAPI.Document(try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) }))
        let output = try OpenAPI.Generator(document, profile: .init(namespace: "Shop")).output()
        func origins(_ name: String) throws -> Int {
            try #require(output.types[name] ?? output.contracts[name]).ranges(of: #"HTTP.Target.Origin("https://files.shop.example")"#).count
        }
        #expect(try origins("API.Files") == 1)
        #expect(try origins("API.Quotes") == 1)
        #expect(try origins("API.Notes") == 0)
        #expect(try #require(output.contracts["API.Files"]).contains("import HTTP_Router\n"))
        #expect(try #require(output.types["Support"]).contains(#"public static let origins: [String] = ["https://files.shop.example"]"#))
        #expect(OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element)).isComplete)
    }

    @Test(arguments: [
        ("https://stream-api.{region}.shop.example/v2", "stream-"),
        ("https://{x-account}.api.{region}.shop.example", "{x-account}."),
        ("https://{X-Trace}.api.{region}.shop.example", nil),
        ("https://{region}.api.{region}.shop.example", nil),
        ("http://stream-api.{region}.shop.example", nil),
        ("https://files.{region}.shop.example", nil),
        ("https://api.{region}.shop.example/v2", nil),
        ("https://stream.shop.example", nil),
    ])
    func `a server that is the first one with more before its host is a prefix of the client's origin`(url: String, prefix: String?) throws {
        let parameters = #"[{"name": "X-Account", "in": "header", "required": true}, {"name": "X-Trace", "in": "header"}]"#
        let text = """
            {"openapi": "3.1.0", "info": {"title": "Shop", "version": "1"}, "servers": [{"url": "https://api.{region}.shop.example/v1"}],
             "paths": {"/files": {"get": \(Self.operation(#""servers": [{"url": "\#(url)"}], "parameters": \#(parameters), "#))}}}
            """
        let document = try OpenAPI.Document(try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) }))
        let output = try OpenAPI.Generator(document, profile: .init(namespace: "Shop")).output()
        let written = try #require(output.contracts["API.Files"])
        #expect(written.contains("HTTP.Target.Prefix(") == (prefix != nil))
        if let prefix { #expect(written.contains("        HTTP.Target.Prefix(\"\(prefix)\")\n    }")) }
        #expect(written.contains("HTTP.Target.Origin(") == !url.contains("{"))
        #expect(OpenAPI.Generator.Coverage(output, sources: [written]).isComplete)
    }

    @Test(arguments: [
        ("https://{x-account}.files.{region}.shop.example", "{x-account}.files.{region}.shop.example"),
        ("https://other.{region}.shop.example/v2", "other.{region}.shop.example"),
        ("https://{x-account}.files.shop.example", nil),
        ("https://{X-Trace}.files.{region}.shop.example", nil),
        ("http://other.{region}.shop.example", nil),
    ])
    func `a server of another host that shares a name with the first one is taken from the client's host`(url: String, host: String?) throws {
        let parameters = #"[{"name": "X-Account", "in": "header", "required": true}, {"name": "X-Trace", "in": "header"}]"#
        let text = """
            {"openapi": "3.1.0", "info": {"title": "Shop", "version": "1"}, "servers": [{"url": "https://api.{region}.shop.example/v1"}],
             "paths": {"/files": {"get": \(Self.operation(#""servers": [{"url": "\#(url)"}], "parameters": \#(parameters), "#))}}}
            """
        let document = try OpenAPI.Document(try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) }))
        let output = try OpenAPI.Generator(document, profile: .init(namespace: "Shop")).output()
        let written = try #require(output.contracts["API.Files"])
        #expect(written.contains("HTTP.Target.Host(") == (host != nil))
        if let host { #expect(written.contains("        HTTP.Target.Host(\"\(host)\", from: \"api.{region}.shop.example\")\n    }")) }
        #expect(OpenAPI.Generator.Coverage(output, sources: [written]).isComplete)
    }
}

extension `OpenAPI Interface Tests` {

    @Test
    func `the types and the contracts are modules of their own, and the second exports the first`() throws {
        let reply = ##"{"$ref": "#/components/schemas/order"}"##
        let output = try Self.output(
            paths: #"{"/orders": {"get": \#(Self.operation(reply: reply))}}"#,
            schemas: #"{"order": {"type": "object", "properties": {"id": {"type": "string"}}}}"#
        )
        let modules = output.modules()
        #expect(modules.map(\.name) == ["Shop Types", "Shop"])
        #expect(modules.first?.files["Support"] == nil)
        #expect(modules.last?.files["Exports"] == "@_exported public import Shop_Types\n")
        #expect(modules.first?.files.map(\.element).joined().contains("public struct Order: ") == true)
        let contracts = try #require(modules.last?.files.filter { $0.name.hasPrefix("Contracts.") })
        #expect(contracts.map(\.element).allSatisfy { ($0.contains("Shop.") || $0.contains("extension Shop {")) == $0.contains("public import Shop_Types\n") })
    }

    static let areas = """
        {"/orders": {"get": \(operation())}, "/orders/{id}/notes": {"get": \(operation())}, "/items": {"get": \(operation())}, "/shops": {"get": \(operation())}}
        """

    @Test
    func `the contracts of a small interface stand in one module, under a type of that module`() throws {
        let modules = try Self.output(paths: Self.areas).modules()
        #expect(modules.map(\.name) == ["Shop Types", "Shop"])
        let holder = try #require(modules.last?.files["Contracts"])
        #expect(holder.contains("public enum ShopContracts {}"))
        #expect(holder.contains("extension Shop {\n    public typealias API = ShopContracts.API\n}"))
        let written = modules.flatMap { $0.files.map(\.element) }.joined()
        #expect(written.contains("extension ShopContracts.API.Orders: HTTP.Interface {}"))
        #expect(!written.contains("extension Shop.API"))
    }

    @Test
    func `the contracts of a large interface stand in modules by area, below the root and the chain`() throws {
        let modules = try Self.output(paths: Self.areas).modules(files: 60, types: 1_000_000, contracts: 14_000)
        #expect(modules.map(\.name) == ["Shop Types", "Shop Contracts 1", "Shop Contracts 2", "Shop"])
        let first = modules[1].files.map(\.element).joined()
        #expect(first.contains("extension ShopContracts1.Orders.Notes: HTTP.Interface {}"))
        #expect(!first.contains("import Shop_Contracts_"))
        let own = try #require(modules.last).files
        #expect(own["Exports"]?.contains("@_exported public import Shop_Contracts_2\n") == true)
        let whole = own.map(\.element).joined()
        #expect(whole.contains("extension ShopContracts.API {\n    public typealias Orders = ShopContracts1.Orders\n}"))
        #expect(whole.contains("extension Shop {\n    public struct Path: Sendable {"))
        #expect(!whole.contains("ShopContracts1.Orders: HTTP.Interface"))
    }

    @Test
    func `an area over the limit gives its own areas modules, under names that stand for it`() throws {
        let modules = try Self.output(paths: Self.areas).modules(files: 60, types: 1_000_000, contracts: 7_000)
        let notes = try #require(modules.first { $0.files.contains { $0.element.contains("struct Notes: ") } })
        let orders = try #require(modules.first { $0.files.contains { $0.element.contains("struct Orders: ") } })
        #expect(notes.name == "Shop Contracts 1")
        #expect(notes.files["Contracts"] == "public enum ShopContracts1 {}\n\nextension ShopContracts1 {\n    public enum Orders {}\n}\n")
        #expect(orders.name != notes.name)
        #expect(orders.files.contains { $0.element.contains("public typealias Notes = ShopContracts1.Orders.Notes") })
        #expect(orders.files.contains { $0.element.contains("public import Shop_Contracts_1\n") })
    }

    @Test
    func `a long chain of calls stands in modules that depend only on those before them`() throws {
        let modules = try Self.output(paths: Self.areas).modules(files: 60, types: 1_000_000, contracts: 1_000_000, calls: 700)
        #expect(modules.map(\.name).first == "Shop Types")
        #expect(modules.map(\.name).dropFirst() == ["Shop Calls 1", "Shop Calls 2", "Shop"])
        let texts = modules.map { $0.files.filter { $0.name != "Exports" }.map(\.element).joined() }
        #expect(texts[1].contains("public struct API: ") && texts[1].contains("public struct Path: Sendable {"))
        #expect(!texts[1].contains("import Shop_Calls_2\n") && !texts[2].contains("import Shop\n"))
        #expect(texts[2].contains("public import Shop_Calls_1\n"))
        #expect(texts[3].contains("extension Shop.Path {\n    public var shops: Shop.Path.Shops { .init(contract: contract) }\n}"))
        #expect(modules.last?.files["Exports"]?.contains("@_exported public import Shop_Calls_2\n") == true)
    }

    @Test
    func `a call that gives the headers of its reply takes the namespace from the module of its contract`() throws {
        let headers = #"{"X-Shard": {"schema": {"type": "string"}}}"#
        let reply = #"{"responses": {"200": {"description": "", "headers": \#(headers), "content": {"application/json": {"schema": {"type": "string"}}}}}}"#
        let paths = #"{"/orders": {"get": \#(reply)}, "/items": {"get": \#(reply)}}"#
        let modules = try Self.output(paths: paths).modules(files: 60, types: 1_000_000, contracts: 2_000)
        let texts = modules.flatMap { $0.files.map(\.element) }
        let calls = texts.filter { $0.contains("Reply(") && $0.contains("extension Shop.Path") }
        #expect(!calls.isEmpty)
        #expect(calls.allSatisfy { $0.contains("public import Shop_Contracts_") && !$0.contains("import Shop_Types\n") })
    }

    @Test
    func `a contract whose request types stand in another module imports only what it still names`() throws {
        let body = #"{"content": {"application/x-www-form-urlencoded": {"x-style": "dotted", "schema": {"type": "object", "properties": {"note": {"type": "string"}}}}}}"#
        let paths = #"{"/orders": {"post": {"requestBody": \#(body), "responses": {"204": {"description": ""}}}}}"#
        let modules = try Self.output(paths: paths).modules(files: 60, types: 1_000_000, contracts: 2_000)
        let texts = modules.flatMap { $0.files.map(\.element) }
        let route = try #require(texts.first { $0.contains("in: .dotted") })
        let request = try #require(texts.first { $0.contains("public struct Create: ") || $0.contains("public struct Post: ") })
        #expect(route != request)
        let imports = route.split(separator: "\n").filter { $0.contains("import ") }
        #expect(imports.contains("import Form") && !imports.contains("public import Form"))
        #expect(!imports.contains { $0.hasSuffix("import JSON") })
        #expect(request.contains("public import Form\n"))
    }

    static let circle = """
        {"cart": {"type": "object", "properties": {"order": {"$ref": "#/components/schemas/order"}}},
         "order": {"type": "object", "properties": {"buyer": {"$ref": "#/components/schemas/buyer"}, "note": {"$ref": "#/components/schemas/note"}}},
         "buyer": {"type": "object", "properties": {"last": {"$ref": "#/components/schemas/order"}}},
         "note": {"type": "object", "properties": {"text": {"type": "string"}}}}
        """

    @Test
    func `the types of a large interface stand in modules that import only those below, and a circle stays whole`() throws {
        let reply = ##"{"$ref": "#/components/schemas/cart"}"##
        let output = try Self.output(paths: #"{"/carts": {"get": \#(Self.operation(reply: reply))}}"#, schemas: Self.circle)
        let modules = output.modules(files: 60, types: 100, contracts: 1_000_000)
        #expect(modules.map(\.name) == ["Shop Types 1", "Shop Types 2", "Shop Types", "Shop"])
        let texts = modules.map { $0.files.filter { $0.name != "Exports" }.map(\.element).joined() }
        #expect(texts[0].contains("public struct Note: "))
        #expect(texts[1].contains("public struct Order: ") && texts[1].contains("public struct Buyer: "))
        #expect(texts[1].contains("public import Shop_Types_1\n") && !texts[1].contains("import Shop_Types\n"))
        #expect(texts[2].contains("public struct Cart: ") && texts[2].contains("public import Shop_Types_2\n"))
        #expect(modules[2].files["Exports"] == "@_exported public import Shop_Types_1\n@_exported public import Shop_Types_2\n")
        #expect(texts[3].contains("public import Shop_Types\n"))
    }

    @Test
    func `a contract that names only the failure does not import the first module of types`() throws {
        let one = Self.operation(reply: #"{"type": "string"}"#)
        let output = try Self.output(paths: #"{"/version": {"get": \#(one)}}"#, schemas: Self.circle)
        let modules = output.modules(files: 60, types: 100, contracts: 1_000_000)
        let texts = try #require(modules.last?.files.filter { $0.name != "Exports" && $0.element.contains("Shop.Failure") }.map(\.element))
        #expect(!texts.isEmpty)
        #expect(texts.allSatisfy { $0.contains("public import Shop_Types\n") && !$0.contains("import Shop_Types_1\n") })
    }

    @Test
    func `a file keeps the imports of each file its declarations came from, also when they are apart`() throws {
        let one = Self.operation(reply: #"{"type": "string"}"#)
        let output = try Self.output(paths: #"{"/orders": {"get": \#(one)}}"#)
        let routes = try #require(output.modules().last?.files.filter { $0.element.contains("@HTTP.Route<") })
        #expect(!routes.map(\.element).isEmpty)
        #expect(routes.allSatisfy { $0.element.contains("import HTTP_Router_Interface\n") })
    }

    @Test(arguments: [1, 3, 60])
    func `a module's declarations are spread over at most the files asked for, and none is lost`(limit: Int) throws {
        let one = Self.operation(reply: #"{"type": "object", "properties": {"id": {"type": "string"}}}"#)
        let output = try Self.output(paths: #"{"/orders": {"get": \#(one), "post": \#(one)}, "/items": {"get": \#(one)}}"#)
        let contracts = try #require(output.modules(files: limit, types: 1_000_000, contracts: 1_000_000).last?.files.filter { $0.name.hasPrefix("Contracts.") })
        #expect(contracts.count <= limit)
        let written = contracts.map(\.element).joined()
        for file in output.contracts.map(\.element) {
            for line in file.split(separator: "\n") where line.hasPrefix("extension ") {
                let isRoot = line == "extension Shop {" && file.contains("struct API: ")
                let placed = isRoot ? "extension ShopContracts {" : line.replacing("Shop.API", with: "ShopContracts.API")
                #expect(written.contains("\(placed)\n"))
            }
        }
    }
}

extension `OpenAPI Interface Tests` {

    @Test
    func `a multipart body passes a field named like a keyword without backticks`() throws {
        let schema = #"{"type": "object", "properties": {"public": {"type": "boolean"}, "file": {"type": "string", "format": "binary"}}}"#
        let operation = #"{"requestBody": {"content": {"multipart/form-data": {"schema": \#(schema)}}}, "responses": {}}"#
        let output = try Self.output(paths: #"{"/files": {"post": \#(operation)}}"#)
        let text = try #require(output.contracts["API.Files"])
        #expect(text.contains("public: values.`public`"))
    }
}

extension `OpenAPI Interface Tests` {

    static let binaries = #"""
        {"File": {"type": "object", "required": ["content"], "properties": {
            "content": {"type": "string", "format": "byte"},
            "key": {"type": "string", "contentEncoding": "base64url"},
            "parts": {"type": "array", "items": {"type": "string", "contentEncoding": "base64"}},
            "seal": {"anyOf": [{"type": "string", "format": "byte"}, {"type": "null"}]},
            "name": {"type": "string"},
            "note": {"type": "string", "description": "Base64 text."}}}}
        """#

    static var files: String {
        let file = ##"{"$ref": "#/components/schemas/File"}"##
        return #"""
            {"/files": {"post": {"requestBody": {"content": {"application/json": {"schema": \#(file)}}},
                                 "responses": {"200": {"description": "", "content": {"application/json": {"schema": \#(file)}}}}}}}
            """#
    }

    @Test
    func `a text that the description says is Base64 is bytes, however it says so`() throws {
        let output = try Self.output(paths: Self.files, schemas: Self.binaries)
        let text = (output.types.map(\.element) + output.contracts.map(\.element)).joined()
        #expect(text.contains("public var content: IETF.RFC.`4648`.Base64.Bytes\n"))
        #expect(text.contains("public var key: IETF.RFC.`4648`.Base64.URL.Bytes?\n"))
        #expect(text.contains("public var parts: [IETF.RFC.`4648`.Base64.Bytes]?\n"))
        #expect(text.contains("public var seal: IETF.RFC.`4648`.Base64.Bytes?\n"))
        #expect(text.contains("public var name: String?\n"))
        #expect(text.contains("public var note: String?\n"))
        #expect(text.contains("public import IETF_RFC_4648\n"))
    }

    @Test
    func `the formats a protobuf generator states for bytes and field masks are typed`() throws {
        let schemas = #"""
            {"Page": {"type": "object", "properties": {
                "token": {"type": "string", "format": "bytes"},
                "mask": {"type": "string", "format": "field-mask"}}}}
            """#
        let page = ##"{"$ref": "#/components/schemas/Page"}"##
        let paths = #"{"/pages": {"post": {"requestBody": {"content": {"application/json": {"schema": \#(page)}}}, "responses": {}}}}"#
        let output = try Self.output(paths: paths, schemas: schemas)
        let text = (output.types.map(\.element) + output.contracts.map(\.element)).joined()
        #expect(text.contains("public var token: IETF.RFC.`4648`.Base64.Bytes?\n"))
        #expect(text.contains("public var mask: Coder::Coder.Text<Google.ProtocolBuffers.FieldMask>?\n"))
    }

    @Test
    func `the profile states the format a description tells only in prose`() throws {
        let profile = OpenAPI.Generator.Profile(namespace: "Shop", formats: ["File": ["note": "byte", "parts": "base64url"]])
        let output = try Self.output(paths: Self.files, schemas: Self.binaries, profile: profile)
        let text = (output.types.map(\.element) + output.contracts.map(\.element)).joined()
        #expect(text.contains("public var note: IETF.RFC.`4648`.Base64.Bytes?\n"))
        #expect(text.contains("public var parts: [IETF.RFC.`4648`.Base64.URL.Bytes]?\n"))
    }

    @Test(arguments: [
        (formats: ["File": ["nothing": "byte"]] as OpenAPI.Map<OpenAPI.Map<String>>, refusal: "formats File.nothing: the description has no such property of this schema"),
        (formats: ["Gone": ["note": "byte"]] as OpenAPI.Map<OpenAPI.Map<String>>, refusal: "formats Gone.note: the description has no such property of this schema"),
        (
            formats: ["File": ["note": "rot13"]] as OpenAPI.Map<OpenAPI.Map<String>>,
            refusal: "formats File.note: the format is not one the generator has a type for, nor text, or the property holds no text"
        ),
    ])
    func `an entry that does not fit the description is refused`(formats: OpenAPI.Map<OpenAPI.Map<String>>, refusal: String) throws {
        let profile = OpenAPI.Generator.Profile(namespace: "Shop", formats: formats)
        let error = #expect(throws: OpenAPI.Generator.Error.self) {
            try Self.output(paths: Self.files, schemas: Self.binaries, profile: profile)
        }
        guard case .profile(let refusals)? = error else {
            Issue.record("the profile was not refused")
            return
        }
        #expect(refusals.map(\.description) == [refusal])
    }
}

extension `OpenAPI Interface Tests` {

    @Test
    func `a parameter that is Base64 is bytes, in a path and in a query`() throws {
        let output = try Self.output(
            paths: #"""
                {"/keys/{key}": {"get": {"parameters": [
                    {"name": "key", "in": "path", "required": true, "schema": {"type": "string", "contentEncoding": "base64url"}},
                    {"name": "after", "in": "query", "schema": {"type": "string", "format": "byte"}}],
                  "responses": {"200": {"description": ""}}}}}
                """#
        )
        let text = (output.types.map(\.element) + output.contracts.map(\.element)).joined()
        #expect(text.contains("get(key: IETF.RFC.`4648`.Base64.URL.Bytes, _ query:"))
        #expect(text.contains("HTTP.Segment.form(IETF.RFC.`4648`.Base64.URL.Bytes.self)"))
        #expect(text.contains("public var after: IETF.RFC.`4648`.Base64.Bytes?\n"))
        #expect(OpenAPI.Generator.Coverage(output, sources: (output.types.map(\.element) + output.contracts.map(\.element))).isComplete)
    }
}

extension `OpenAPI Interface Tests` {

    @Test
    func `a property named like the Swift module gives a type that does not hide it`() throws {
        let output = try Self.output(
            paths: #"""
                {"/banks": {"get": \#(Self.operation(reply: ##"{"$ref": "#/components/schemas/Bank"}"##))}}
                """#,
            schemas: #"""
                {"Bank": {"type": "object", "properties": {"swift": {"type": "object", "properties": {"code": {"type": "string"}}}}}}
                """#
        )
        #expect(output.types.map(\.element).joined().contains("public struct SwiftValue: "))
    }
}

extension `OpenAPI Interface Tests` {

    @Test
    func `the count of a route is one for each run of its fixed words, and one`() throws {
        let get = Self.operation(reply: #"{"type": "string"}"#)
        let output = try Self.output(paths: #"{"/orders/all": {"get": \#(get)}, "/orders/{order_id}/items": {"get": \#(get)}}"#)
        let counted = OpenAPI.Generator.Output.counted(output.modules())
        let text = try #require(counted.first?.files["Routes Tests"])

        #expect(counted.map(\.name) == ["Shop"])
        #expect(text.hasPrefix("#if (os(macOS) || os(Linux)) && !DEBUG\n    import Benchmark\n    import Shop\n    import Testing\n"))
        #expect(text.contains("Self.record(\"ShopContracts.API.Orders.All.Get.route\", expected: 2)"))
        #expect(text.contains("Self.record(\"ShopContracts.API.Orders.Items.Get.route\", expected: 3)"))
    }

    @Test
    func `the count of a route has one more for a word above 15 bytes that is split from others`() throws {
        let get = Self.operation(reply: #"{"type": "string"}"#)
        let output = try Self.output(
            paths: #"{"/orders/fifteen-letters": {"get": \#(get)}, "/orders/sixteen-letters-": {"get": \#(get)}, "/{order_id}/regenerate_secret": {"get": \#(get)}}"#
        )
        let text = try #require(OpenAPI.Generator.Output.counted(output.modules()).first?.files["Routes Tests"])
        let counts = text.split(separator: "\n").filter { $0.contains("Self.record(") }.compactMap { $0.split(separator: "expected: ").last?.first }

        #expect(counts == ["2", "3", "2"])
    }

    @Test
    func `the count of a route has one more for a word of its media type above 15 bytes`() throws {
        let body = { (type: String) in
            #"{"post": {"requestBody": {"content": {"\#(type)": {}}}, "responses": {"200": {"description": "done"}}}}"#
        }
        let output = try Self.output(
            paths: #"{"/short": \#(body("application/x-tar")), "/long": \#(body("application/offset+octet-stream"))}"#
        )
        let text = try #require(OpenAPI.Generator.Output.counted(output.modules()).first?.files["Routes Tests"])
        let counts = text.split(separator: "\n").filter { $0.contains("Self.record(") }.compactMap { $0.split(separator: "expected: ").last?.first }

        #expect(counts == ["2", "3"])
    }
}

extension `OpenAPI Interface Tests` {

    @Test
    func `the support types hold their value without an indirect case, which crashes the compiler`() throws {
        let reply = ##"""
            {"type": "object", "properties": {"buyer": {"x-expansionResources": {"oneOf": []}, "anyOf": [{"type": "string"}, {"$ref": "#/components/schemas/buyer"}]}}}
            """##
        let output = try Self.output(
            paths: #"{"/orders": {"get": \#(Self.operation(reply: reply))}}"#,
            schemas: #"{"buyer": {"type": "object", "properties": {"id": {"type": "string"}}}}"#
        )
        let support = try #require(output.types["Support"])
        #expect(!support.contains("    indirect case "))
        #expect(support.contains("public struct Indirect<Value: Hashable & Sendable & JSON.Coded>"))
        #expect(support.contains("case object(Shop.Indirect<Value>)\n"))
        #expect(
            support.split(separator: "\n").map { $0.drop(while: \.isWhitespace) }.filter { $0.hasPrefix("//") }
                .allSatisfy { $0.hasPrefix("// TRACKING:") }
        )
    }
}

extension `OpenAPI Interface Tests` {

    static func all(_ output: OpenAPI.Generator.Output) -> [String] {
        output.types.map(\.element) + output.contracts.map(\.element)
    }

    @Test
    func `a path word that @Interface declares for itself is told apart from it`() throws {
        let output = try Self.output(paths: #"{"/safety/cases/{id}": {"get": \#(Self.operation())}}"#)
        #expect(output.record.operations["GET /safety/cases/{id}"] == "safety.casesValue.get(id:)")
        let text = Self.all(output).joined()
        #expect(text.contains("var casesValue: Shop.API.Safety.CasesValue { get }"))
        #expect(text.contains("\"safety/cases\""))
        #expect(OpenAPI.Generator.Coverage(output, sources: Self.all(output)).isComplete)
    }

    @Test
    func `a path word that is the namespace's own name does not hide the namespace`() throws {
        let output = try Self.output(paths: #"{"/models/shop/{id}": {"get": \#(Self.operation())}}"#)
        #expect(output.record.operations["GET /models/shop/{id}"] == "models.shopValue.get(id:)")
        #expect(Self.all(output).joined().contains("ShopValue"))
        let chain = output.modules().flatMap { $0.files.map(\.element) }.joined()
        #expect(chain.contains("public var shop: Shop.Path.Models.ShopStep {"))
        #expect(OpenAPI.Generator.Coverage(output, sources: Self.all(output)).isComplete)
    }

    @Test
    func `a step named as the namespace does not hide the namespace`() throws {
        let one = #"{"get": \#(Self.operation()), "delete": \#(Self.operation())}"#
        let output = try Self.output(
            paths: #"{"/models/shop": {"post": \#(Self.operation())}, "/models/shop/{id}": \#(one)}"#,
            profile: .init(namespace: "Shop", steps: ["/models/shop/{id}": "shop"])
        )
        let chain = output.modules().flatMap { $0.files.map(\.element) }.joined()

        #expect(output.record.calls["DELETE /models/shop/{id}"] == "models.shop(_:).delete")
        #expect(chain.contains("public func shop(_ id: String) -> Shop.Path.Models.ShopStep2 {"))
        #expect(!chain.contains("struct Shop:"))
    }

    @Test
    func `a long route reads each literal segment with the value after it, and a short one apart`() throws {
        let long = "/v1/a/{a}/b/{b}/c/{c}/d/{d}/e/{e}/f"
        let output = try Self.output(
            paths: #"{"\#(long)": {"get": \#(Self.operation())}, "/a/{a}": {"get": \#(Self.operation())}}"#
        )
        let text = output.modules().flatMap { $0.files.map(\.element) }.joined()
        #expect(text.contains(#"HTTP.Segment.Value<String>(after: "e")"#))
        #expect(text.contains("\"a\"\n        \\.a"))
        #expect(OpenAPI.Generator.Coverage(output, sources: Self.all(output)).isComplete)
    }

    @Test
    func `a query written into a path is a fixed query of its route, beside the plain operation`() throws {
        let operation = Self.operation()
        let output = try Self.output(
            paths: #"""
                {"/responses": {"post": \#(operation)}, "/responses?beta=true": {"post": \#(operation)},
                 "/responses/{response_id}?beta=true": {"get": \#(operation), "delete": \#(operation)}}
                """#
        )
        #expect(output.gaps.isEmpty)
        #expect(output.record.operations["POST /responses"] == "responses.create()")
        #expect(output.record.operations["POST /responses?beta=true"] == "responses.createBeta()")
        #expect(output.record.operations["GET /responses/{response_id}?beta=true"] == "responses.getBeta(responseId:)")
        #expect(output.record.operations["DELETE /responses/{response_id}?beta=true"] == "responses.deleteBeta(responseId:)")
        let text = Self.all(output).joined()
        #expect(text.contains("\"responses\"\n        HTTP.Query.Pair(\"beta\", \"true\")\n"))
        #expect(!text.contains("?beta=true\""))
        #expect(OpenAPI.Generator.Coverage(output, sources: Self.all(output)).isComplete)
    }

    @Test
    func `a required query parameter fixed with const is sent by the route, not asked of the caller`() throws {
        let parameters = #"""
            [{"name": "uploadType", "in": "query", "required": true, "schema": {"type": "string", "const": "media"}},
             {"name": "part", "in": "query", "schema": {"type": "string"}}]
            """#
        let operation = Self.operation(#""parameters": \#(parameters), "#)
        let output = try Self.output(paths: #"{"/orders": {"post": \#(operation)}}"#)
        #expect(output.gaps.isEmpty)
        #expect(output.record.operations["POST /orders"] == "orders.create(_:)")
        let text = Self.all(output).joined()
        #expect(text.contains("HTTP.Query.Pair(\"uploadType\", \"media\")\n"))
        #expect(!text.contains("var uploadType"))
        #expect(OpenAPI.Generator.Coverage(output, sources: Self.all(output)).isComplete)
    }

    @Test
    func `a form body keeps the keys its description allows beside the named ones`() throws {
        let body = #"{"type": "object", "properties": {"name": {"type": "string"}}, "additionalProperties": {"type": "string"}}"#
        let output = try Self.output(
            paths: #"{"/orders": {"post": {"requestBody": {"content": {"application/x-www-form-urlencoded": {"schema": \#(body)}}}, "responses": {}}}}"#
        )
        let text = Self.all(output).joined()
        #expect(text.contains("        @Remaining\n        public var additional: [String: String]\n"))
        #expect(!text.contains("@Rest\n"))
    }
}

extension `OpenAPI Interface Tests` {

    static let named = #"""
        {"/v1/topics/{name}/publish": {"post": {"parameters": [{"name": "name", "in": "path", "required": true,
            "allowReserved": true, "schema": {"type": "string"}}], "responses": {}}},
         "/v1/{project}/topics": {"get": {"parameters": [{"name": "project", "in": "path", "required": true,
            "schema": {"type": "string"}}], "responses": {}}}}
        """#

    @Test
    func `a path parameter marked as reserved, or named so by the profile, keeps its slashes`() throws {
        func kept(_ output: OpenAPI.Generator.Output) -> Int {
            output.contracts.map(\.element).joined().ranges(of: "HTTP.Segments.Reserved<String>(following: 1)").count
        }
        #expect(kept(try Self.output(paths: Self.named)) == 1)
        let profiled = try Self.output(paths: Self.named, profile: .init(namespace: "Shop", reserved: ["project"]))
        #expect(kept(profiled) == 2)
        #expect(OpenAPI.Generator.Coverage(profiled, sources: profiled.contracts.map(\.element)).isComplete)
    }

    @Test
    func `a path parameter that GitHub marks as several segments keeps its slashes`() throws {
        let paths = Self.named.replacing(#""allowReserved": true"#, with: #""x-multi-segment": true"#)
        let output = try Self.output(paths: paths)
        #expect(output.contracts.map(\.element).joined().contains("HTTP.Segments.Reserved<String>(following: 1)"))
        #expect(OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element)).isComplete)
    }

    @Test
    func `an entry that names no path parameter is refused`() throws {
        let error = #expect(throws: OpenAPI.Generator.Error.self) {
            try Self.output(paths: Self.named, profile: .init(namespace: "Shop", reserved: ["gone"]))
        }
        guard case .profile(let refusals)? = error else {
            Issue.record("the profile was not refused")
            return
        }
        #expect(refusals.map(\.description) == ["reserved gone: nothing the generator writes has this entry"])
    }

    static let verbs = #"""
        {"/v1/projects/{project_id}/topics/{topic_id}": {"get": {"parameters": [
            {"name": "project_id", "in": "path", "required": true, "schema": {"type": "string"}},
            {"name": "topic_id", "in": "path", "required": true, "schema": {"type": "string"}}],
            "responses": {"204": {"description": ""}}}},
        "/v1/projects/{project_id}/topics/{topic_id}:publish": {"post": {"parameters": [
            {"name": "project_id", "in": "path", "required": true, "schema": {"type": "string"}},
            {"name": "topic_id", "in": "path", "required": true, "schema": {"type": "string"}}],
            "responses": {"204": {"description": ""}}}},
        "/v1/projects/{project_id}/schemas:validate": {"post": {"parameters": [
            {"name": "project_id", "in": "path", "required": true, "schema": {"type": "string"}}],
            "responses": {"204": {"description": ""}}}}}
        """#

    static let publish = #"""
        {"/v2/publish/{destination}": {"post": {"parameters": [
            {"name": "destination", "in": "path", "required": true, "schema": {"type": "string"}}],
            "responses": {"204": {"description": ""}}}}}
        """#

    @Test
    func `a verb that the spelling names is an action of the place it follows`() throws {
        let spelling = OpenAPI.Generator.Profile.Spelling(verb: ":")
        let output = try Self.output(paths: Self.verbs, profile: .init(namespace: "Shop", spelling: spelling))
        let calls = output.record.operations
        #expect(calls["GET /v1/projects/{project_id}/topics/{topic_id}"] == "v1.projects.topics.get(projectId:topicId:)")
        #expect(calls["POST /v1/projects/{project_id}/topics/{topic_id}:publish"] == "v1.projects.topics.publish(projectId:topicId:)")
        #expect(calls["POST /v1/projects/{project_id}/schemas:validate"] == "v1.projects.schemas.validate(projectId:)")
        #expect(output.contracts.map(\.element).joined().contains("HTTP.Segment.Value<String>(ending: \":publish\")"))
        #expect(output.gaps.isEmpty)
    }

    @Test
    func `a parameter that the profile names as an address carries its query`() throws {
        let profile = OpenAPI.Generator.Profile(namespace: "Shop", addresses: ["destination"])
        let output = try Self.output(paths: Self.publish, profile: profile)
        #expect(output.contracts.map(\.element).joined().contains("HTTP.Segments.Address<String>()"))
        #expect(OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element)).isComplete)
        #expect(throws: OpenAPI.Generator.Error.self) {
            try Self.output(paths: Self.publish, profile: .init(namespace: "Shop", addresses: ["gone"]))
        }
    }
}

extension `OpenAPI Interface Tests` {

    @Test
    func `a schema no operation refers to is written when the profile names it`() throws {
        let paths = "{\"/items\": {\"get\": \(Self.operation())}}"
        let schemas = "{\"Note\": {\"type\": \"object\", \"properties\": {\"text\": {\"type\": \"string\"}}}}"
        let without = try Self.output(paths: paths, schemas: schemas)
        let with = try Self.output(paths: paths, schemas: schemas, profile: .init(namespace: "Shop", records: ["Note"]))
        #expect(!without.types.names.contains("Types.Note"))
        #expect(with.types.names.contains("Types.Note"))
        #expect(throws: OpenAPI.Generator.Error.self) {
            try Self.output(paths: paths, schemas: schemas, profile: .init(namespace: "Shop", records: ["Absent"]))
        }
    }

    @Test
    func `a route whose place ends in a word is tried before the one that takes the whole place`() throws {
        let place = #"{"name": "id", "in": "path", "required": true, "schema": {"type": "string"}}"#
        let get = #"{"get": {"parameters": [\#(place)], "responses": {"204": {"description": ""}}}}"#
        let paths = #"{"/topics/{id}": \#(get), "/topics/{id}:getPolicy": \#(get)}"#
        let profile = OpenAPI.Generator.Profile(namespace: "Shop", spelling: .init(verb: ":"))
        let output = try Self.output(paths: paths, profile: profile)
        let text = try #require(output.contracts["API.Topics"])
        let functions = text.split(separator: "\n").compactMap { line in line.firstRange(of: "func ").map { String(line[$0.lowerBound...]) } }
        #expect(
            functions == [
                "func getPolicy(id: String) async throws(Shop.Failure)",
                "func get(id: String) async throws(Shop.Failure)",
            ]
        )
    }

    @Test
    func `the profile names the module where it is not the namespace`() throws {
        let paths = "{\"/items\": {\"get\": \(Self.operation())}}"
        let profile = OpenAPI.Generator.Profile(namespace: "Shop", module: "Shop API")
        #expect(try Self.output(paths: paths, profile: profile).modules().map(\.name) == ["Shop Types", "Shop API"])
    }

    @Test
    func `the profile names the module of the types where a word of the namespace is written apart`() throws {
        let paths = "{\"/items\": {\"get\": \(Self.operation())}}"
        let profile = OpenAPI.Generator.Profile(namespace: "Market.BookShop", module: "Market Book Shop", typesModule: "Market Book Shop Types")
        #expect(try Self.output(paths: paths, profile: profile).modules().map(\.name) == ["Market Book Shop Types", "Market Book Shop"])
    }

    @Test
    func `the types of a namespace within another have a module of words, without its dot`() throws {
        let paths = "{\"/items\": {\"get\": \(Self.operation())}}"
        let profile = OpenAPI.Generator.Profile(namespace: "Mall.Shop", module: "Mall Shop")
        #expect(try Self.output(paths: paths, profile: profile).modules().map(\.name) == ["Mall Shop Types", "Mall Shop"])
    }

    @Test
    func `the module that declares the outer namespace is exported by the lowest module of types`() throws {
        let paths = "{\"/items\": {\"get\": \(Self.operation())}}"
        let value = try IETF.RFC.`8259`.Decode.parse(#"{"namespace": "Mall.Shop", "module": "Mall Shop", "outer": "Mall Publications"}"#.utf8.map { Byte($0) })
        let profile = try OpenAPI.Generator.Profile(value)
        let modules = try Self.output(paths: paths, profile: profile).modules()
        #expect(profile.outer == "Mall Publications")
        #expect(modules.first?.files["Exports"] == "@_exported public import Mall_Publications\n")
    }

    @Test
    func `a route with a parameter states the paths that a fixed word takes from it, of its own method`() throws {
        let place = #"{"name": "id", "in": "path", "required": true, "schema": {"type": "string"}}"#
        let taken = #"{"responses": {"204": {"description": ""}}}"#
        let taking = #"{"parameters": [\#(place)], "responses": {"204": {"description": ""}}}"#
        let paths = #"{"/items/{id}": {"post": \#(taking), "get": \#(taking)}, "/items/all": {"post": \#(taken)}}"#
        let text = try #require(try Self.output(paths: paths, profile: .init(namespace: "Shop")).contracts["API.Items"])
        #expect(text.ranges(of: "HTTP.Segments.Except(\"items/all\")").count == 1)
        let counted = OpenAPI.Generator.Output.counted([.init(name: "Shop", files: ["Contracts": text])])
        let routes = try #require(counted.first?.files["Routes Tests"])
        #expect(routes.ranges(of: "expected: 3)").count == 1)
    }
}

extension `OpenAPI Interface Tests` {

    @Test(arguments: [(1, 4), (3, 6), (10, 13), (17, 21)])
    func `the count of a route has one for each list minimum and one for their list, however its lines break`(lists: Int, expected: Int) throws {
        let parameters = (1...lists).map { #"{"name": "identifier_number_\#($0)", "in": "query", "schema": {"type": "array", "items": {"type": "string"}}}"# }
        let delete = Self.operation(reply: nil, #""parameters": [\#(parameters.joined(separator: ", "))], "#)
        let output = try Self.output(paths: "{\"/items\": {\"delete\": \(delete)}}")
        let text = try #require(OpenAPI.Generator.Output.counted(output.modules()).first?.files["Routes Tests"])

        #expect(text.contains("Self.record(\"ShopContracts.API.Items.Delete.route\", expected: \(expected))"))
    }
}

extension `OpenAPI Interface Tests` {

    @Test
    func `a form body follows the styles its encoding states`() throws {
        let schema = #"{"type": "object", "properties": {"filter": {"type": "object", "properties": {"a": {"type": "string"}}}}}"#
        let body = #"{"content": {"application/x-www-form-urlencoded": {"schema": \#(schema), "encoding": {"filter": {"style": "deepObject"}}}}}"#
        let output = try Self.output(paths: #"{"/orders": {"post": {"requestBody": \#(body), "responses": {}}}}"#)

        #expect(Self.all(output).joined().contains("@Form(keys: .snake)"))
    }

    @Test
    func `members of a union that share a free object each say what theirs holds`() throws {
        let member = { (name: String, field: String) in
            #"{"type": "object", "required": ["kind", "data"], "properties": {"kind": {"type": "string", "enum": ["\#(name)"]}, "data": {"type": "object", "properties": {"\#(field)": {"type": "string"}}}}}"#
        }
        let schemas = ##"""
            {"Event": {"type": "object", "required": ["data"], "properties": {"data": {"type": "object"}},
                       "oneOf": [{"$ref": "#/components/schemas/Made"}, {"$ref": "#/components/schemas/Gone"}]},
             "Made": \##(member("made", "name")), "Gone": \##(member("gone", "reason"))}
            """##
        let reply = ##"{"$ref": "#/components/schemas/Event"}"##
        let output = try Self.output(paths: #"{"/events": {"get": \#(Self.operation(reply: reply))}}"#, schemas: schemas)
        let text = Self.all(output).joined()

        #expect(text.contains("public var name: String?"))
        #expect(text.contains("public var reason: String?"))
    }

    @Test
    func `fixed values without a type are a text of those values`() throws {
        let reply = #"{"type": "object", "properties": {"size": {"enum": ["small", "large"]}}}"#
        let output = try Self.output(paths: #"{"/item": {"get": \#(Self.operation(reply: reply))}}"#)

        #expect(Self.all(output).joined().contains("case small"))
    }

    @Test
    func `an XML reply that states no root name takes the name of its component`() throws {
        let content = ##"{"application/xml": {"schema": {"$ref": "#/components/schemas/Grant"}}}"##
        let output = try Self.output(
            paths: #"{"/grant": {"get": {"responses": {"200": {"description": "", "content": \#(content)}}}}}"#,
            schemas: #"{"Grant": {"type": "object", "properties": {"id": {"type": "string"}}}}"#
        )

        #expect(Self.all(output).joined().contains(#"as: "Grant""#))
    }

    @Test
    func `members of a union that are named alike take the names of their components`() throws {
        let item = #"{"type": "object", "properties": {"object": {"type": "string", "enum": ["item"]}, "id": {"type": "string"}}}"#
        let reply = ##"{"anyOf": [{"$ref": "#/components/schemas/Full"}, {"$ref": "#/components/schemas/Short"}]}"##
        let output = try Self.output(
            paths: #"{"/item": {"get": \#(Self.operation(reply: reply))}}"#,
            schemas: #"{"Full": \#(item), "Short": \#(item)}"#
        )
        let text = Self.all(output).joined()

        #expect(text.contains("case full(Shop.Full)"))
        #expect(text.contains("case short(Shop.Short)"))
    }

    @Test
    func `a name the record keeps for a schema that is gone is given to no other`() throws {
        let reply = ##"{"$ref": "#/components/schemas/Item"}"##
        let output = try Self.output(
            paths: #"{"/item": {"get": \#(Self.operation(reply: reply))}}"#,
            schemas: #"{"Item": {"type": "object", "properties": {"id": {"type": "string"}}}}"#,
            record: .init(types: ["Former": "Item"])
        )

        #expect(output.record.types["Item"] != "Item")
    }
}

extension `OpenAPI Interface Tests` {

    @Test
    func `a choice within a choice leaves the kinds it cannot hold to the members after it`() throws {
        let schemas = ##"""
            {"Part": {"oneOf": [{"type": "string"}, {"$ref": "#/components/schemas/Options"}]},
             "Options": {"type": "object", "properties": {"order": {"type": "string"}}},
             "Sort": {"oneOf": [{"$ref": "#/components/schemas/Part"}, {"type": "array", "items": {"$ref": "#/components/schemas/Part"}}]},
             "Open": {"oneOf": [{"$ref": "#/components/schemas/Loop"}, {"type": "array", "items": {"type": "string"}}]},
             "Loop": {"oneOf": [{"type": "number"}, {"$ref": "#/components/schemas/Loop"}]}}
            """##
        let reply = ##"{"type": "object", "properties": {"sort": {"$ref": "#/components/schemas/Sort"}, "open": {"$ref": "#/components/schemas/Open"}}}"##
        let output = try Self.output(paths: "{\"/orders\": {\"get\": \(Self.operation(reply: reply))}}", schemas: schemas)
        let text = output.modules().flatMap { $0.files.map(\.element) }.joined()

        #expect(text.contains("if json.isString || json.isObject { return .part(try Shop.Part.coder.parse(json: json)) }"))
        #expect(text.contains("if json.isNumber { return .loop(try Shop.Loop.coder.parse(json: json)) }"))
        #expect(!text.contains("if true"))
        #expect(text.contains("case part(Shop.Part)"))
        #expect(!text.contains("case any("))
    }
}

extension `OpenAPI Interface Tests` {

    @Test
    func `a part whose name is a pattern holds the parts of that name, the narrowest pattern first`() throws {
        let binary = #"{"type": "string", "format": "binary"}"#
        let schema = #"{"type": "object", "properties": {"post.{id}": \#(binary), "post.{id}.inputs": \#(binary)}}"#
        let operation = #"{"requestBody": {"content": {"multipart/form-data": {"schema": \#(schema)}}}, "responses": {}}"#
        let output = try Self.output(paths: #"{"/runs": {"post": \#(operation)}}"#)
        let text = try #require(output.contracts["API.Runs"])
        #expect(output.gaps.isEmpty)
        #expect(text.contains("public var postId: [String: HTTP.Body.Multipart.File]"))
        #expect(text.contains("if partName.hasPrefix(\"post.\") && partName.hasSuffix(\".inputs\") {"))
        #expect(text.contains("} else if partName.hasPrefix(\"post.\") {"))
        #expect(text.contains("for (partName, sent) in postIdInputs { parts[partName] = [sent] }"))
        #expect(!text.contains("parts[\"post.{id}\"]"))
    }

    @Test
    func `a part with a name of its own is not taken for one of the pattern parts`() throws {
        let binary = #"{"type": "string", "format": "binary"}"#
        let schema = #"{"type": "object", "properties": {"index": \#(binary), "post.{id}": \#(binary)}}"#
        let operation = #"{"requestBody": {"content": {"multipart/form-data": {"schema": \#(schema)}}}, "responses": {}}"#
        let text = try #require(Self.output(paths: #"{"/runs": {"post": \#(operation)}}"#).contracts["API.Runs"])
        #expect(text.contains("guard let sent = sent.first, partName != \"index\" else { continue }"))
    }
}
