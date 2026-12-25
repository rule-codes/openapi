import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI Interface Tests` {}

extension `OpenAPI Interface Tests` {

    static func output(
        paths: String,
        schemas: String = "{}",
        profile: OpenAPI.Generator.Profile = .init(namespace: "Shop")
    ) throws -> OpenAPI.Generator.Output {
        let text = """
            {"openapi": "3.0.3", "info": {"title": "Shop", "version": "1"},
             "paths": \(paths), "components": {"schemas": \(schemas)}}
            """
        let document = try OpenAPI.Document(try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) }))
        return try OpenAPI.Generator(document, profile: profile).output()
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
    func `a contract holds its operations with their routes, below the root of the profile`() throws {
        let output = try Self.output(
            paths: #"{"/v1/orders/{id}": {"get": \#(Self.operation(reply: #"{"type": "string"}"#))}, "/v2/orders": {"get": {}}}"#,
            profile: .init(namespace: "Shop", root: try #require(OpenAPI.Path("/v1")))
        )
        #expect(output.record.operations.names == ["GET /v1/orders/{id}"])
        let text = try #require(output.files["API.Orders"])
        #expect(
            text.hasSuffix(
                """
                extension Shop.API {
                    @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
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
        let path = try #require(output.files["Path"])
        #expect(path.contains("public func order(_ orderId: String) -> Shop.Path.Order {"))
        let items = try #require(output.files["Path.Items"])
        #expect(items.contains("public func callAsFunction(_ id: String) -> Shop.Path.Items.Item {"))
        #expect(items.contains("{ try await self.contract.items.get(id: self.id) }"))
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
        let text = try #require(output.files["API.Orders"])
        #expect(text.contains("    \(attribute)\n    public struct GetQuery: Hashable, Sendable, Form.Coded {\n        public var tag: [String]?\n"))
    }

    @Test
    func `a body or a reply without a model is named as a gap`() throws {
        let output = try Self.output(
            paths: """
                {"/files": {"post": {"requestBody": {"content": {"image/png": {}}},
                                     "responses": {"200": {"description": "", "content": {"text/html": {}}}}}}}
                """
        )
        #expect(output.gaps.map(\.operation) == ["POST /files", "POST /files"])
        #expect(output.gaps.map(\.kind) == [.body("image/png"), .reply("text/html")])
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
        #expect(output.files["Types.Order"]?.contains("public var buyer: Shop.Buyer?\n") == true)
        #expect(output.files["Types.Buyer"]?.contains("public var last: Shop.Indirect<Shop.Order>?\n") == true)
    }

    @Test
    func `a reply keeps a value the description does not name, and a request has no such case`() throws {
        let state = #"{"type": "object", "properties": {"state": {"type": "string", "enum": ["open", "in"]}}}"#
        let query = #""parameters": [{"name": "state", "in": "query", "schema": {"type": "string", "enum": ["open", "in"]}}], "#
        let output = try Self.output(paths: #"{"/orders": {"get": \#(Self.operation(reply: state, query))}}"#)
        let text = try #require(output.files["API.Orders"])
        #expect(text.contains("    public enum State: String, Hashable, Sendable, Form.Coded {\n        case open\n        case `in`\n    }\n"))
        #expect(text.contains("        case open\n        case `in`\n        case other(String)\n"))
    }
}
