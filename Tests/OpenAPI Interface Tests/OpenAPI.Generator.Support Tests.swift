import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Support Tests` {}

extension `OpenAPI.Generator.Support Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    static func support(servers: String) throws -> String {
        let value = try `OpenAPI.Generator.Profile Tests`.value(
            #"{"openapi": "3.0.3", "info": {"title": "Shop", "version": "1"}, "servers": \#(servers), "paths": {"/a": {"get": \#(Shop.operation())}}}"#
        )
        return try #require(try OpenAPI.Generator(try OpenAPI.Document(value), profile: .init(namespace: "Shop")).output().types["Support"])
    }
}

extension `OpenAPI.Generator.Support Tests` {

    @Test
    func `a server with a name and variables is a function that puts its address together`() throws {
        let servers = #"""
            [{"url": "https://{region}.shop.example/{class}/v1", "x-name": "in region", "variables": {"class": {"default": ""}, "region": {"default": "eu"}, "unused": {"default": "a"}}},
             {"url": "https://files.shop.example", "x-name": "files"}, {"url": "https://api.shop.example"}]
            """#
        let expected = #"""
            extension Shop {
                public static func inRegion(class: String, region: String = "eu", unused: String = "a") -> String {
                    var address = ""
                    address.reserveCapacity(25 + region.utf8.count + `class`.utf8.count)
                    address += "https://"
                    address += region
                    address += ".shop.example/"
                    address += `class`
                    address += "/v1"
                    return address
                }

                public static func files() -> String {
                    "https://files.shop.example"
                }
            }

            """#
        let written = try Self.support(servers: servers)

        #expect(written.contains(expected), "\(written)")
    }

    @Test
    func `servers without names write no function`() throws {
        #expect(try !Self.support(servers: #"[{"url": "https://api.shop.example"}]"#).contains("public static func"))
    }

    @Test
    func `a type of the vendor that has the name of a helper gives the helper another`() throws {
        let output = try Shop.output(
            paths: ##"{"/a": {"get": \##(Shop.operation(reply: ##"{"$ref": "#/components/schemas/Indirect"}"##))}}"##,
            schemas: ##"{"Indirect": {"type": "object", "properties": {"below": {"$ref": "#/components/schemas/Indirect"}}}}"##
        )

        #expect(output.types["Types.Indirect"]?.contains("public var below: Shop.IndirectValue<Shop.Indirect>?") == true)
        #expect(output.types["Support"]?.contains("struct IndirectValue<") == true)
        let helper = output.types["Support"]?.split(separator: "\n").filter { $0.contains("Indirect") } ?? []
        #expect(helper.contains("extension Shop.IndirectValue.Codec {"))
        #expect(helper.allSatisfy { !$0.replacing("IndirectValue", with: "").contains("Indirect") })
    }

    @Test
    func `a form value that may be cleared can be removed or set`() throws {
        let schema = #"{"type": "object", "properties": {"color": {"type": "string", "enum": ["red", "blue", ""]}}}"#
        let output = try Shop.output(
            paths: #"{"/a": {"post": {"requestBody": {"content": {"application/x-www-form-urlencoded": {"schema": \#(schema)}}}, "responses": {}}}}"#
        )

        #expect(Shop.all(output).joined().contains("Shop.Change<Shop.API.A.Request.Create.Color>?"))
        #expect(output.types["Support"]?.contains("public enum Change<Value: Hashable & Sendable>: Hashable, Sendable {\n        case removed\n        case set(Value)\n") == true)
    }

    @Test
    func `a value of XML that holds its own type is nested in a store of its own`() throws {
        let schema = ##"{"type": "object", "xml": {"name": "Item"}, "properties": {"below": {"$ref": "#/components/schemas/Item"}}}"##
        let content = ##""content": {"application/xml": {"schema": {"$ref": "#/components/schemas/Item"}}}"##
        let output = try Shop.output(
            paths: #"{"/a": {"get": {"responses": {"200": {"description": "", \#(content)}}}}}"#,
            schemas: #"{"Item": \#(schema)}"#
        )

        #expect(output.types["Types.Item"]?.contains("public var below: Shop.Nested<Shop.Item>?") == true)
        #expect(output.types["Support"]?.contains("public struct Nested<Value: Hashable & Sendable & XML.Coded>") == true)
    }
}

extension `OpenAPI.Generator.Support Tests` {

    @Test
    func `a loop of types through a value within one, or through one that may be null, is stored indirectly`() throws {
        let output = try Shop.output(
            paths: ##"{"/a": {"get": \##(Shop.operation(reply: ##"{"$ref": "#/components/schemas/order"}"##))}}"##,
            schemas: ##"""
                {"order": {"type": "object", "properties": {"sale": {"type": "object", "properties": {"buyer": {"$ref": "#/components/schemas/buyer"}}}}},
                 "buyer": {"type": "object", "properties": {"last": {"$ref": "#/components/schemas/order"}, "friend": {"anyOf": [{"$ref": "#/components/schemas/friend"}, {"type": "null"}]}}},
                 "friend": {"type": "object", "properties": {"of": {"$ref": "#/components/schemas/buyer"}}}}
                """##
        )

        #expect(output.types["Types.Buyer"]?.contains("public var last: Shop.Indirect<Shop.Order>?\n") == true)
        #expect(output.types["Types.Friend"]?.contains("public var of: Shop.Indirect<Shop.Buyer>?\n") == true)
    }

    @Test
    func `a wide value that may be null is stored indirectly`() throws {
        let fields = (0..<129).map { #""field\#($0)": {"type": "string"}"# }.joined(separator: ", ")
        let output = try Shop.output(
            paths: ##"{"/a": {"get": \##(Shop.operation(reply: ##"{"$ref": "#/components/schemas/order"}"##))}}"##,
            schemas:
                ##"{"order": {"type": "object", "properties": {"wide": {"anyOf": [{"$ref": "#/components/schemas/wide"}, {"type": "null"}]}}}, "wide": {"type": "object", "properties": {\##(fields)}}}"##
        )

        #expect(output.types["Types.Order"]?.contains("public var wide: Shop.Indirect<Shop.Wide>?\n") == true)
    }

    @Test
    func `the modules of a format that a joined list holds are exported, whatever else comes from them`() throws {
        let list = #"{"name": "at", "in": "query", "explode": false, "schema": {"type": "array", "items": {"type": "string", "format": "date-time"}}}"#
        let day = #"{"name": "day", "in": "query", "schema": {"type": "string", "format": "date"}}"#
        let text = try Shop.output(paths: #"{"/a": {"get": {"parameters": [\#(list), \#(day)], "responses": {}}}}"#).contracts.map(\.element).joined()

        #expect(text.contains("public import Form_IETF_RFC_3339\n"))
    }
}
