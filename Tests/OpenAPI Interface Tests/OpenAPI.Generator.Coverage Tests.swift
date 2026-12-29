import Testing

@testable import OpenAPI_Interface

@Suite struct `OpenAPI.Generator.Coverage Tests` {}

extension `OpenAPI.Generator.Coverage Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    static func output() throws -> OpenAPI.Generator.Output {
        let get = Shop.operation()
        return try Shop.output(
            paths: """
                {"/orders": {"get": \(get), "post": \(get)}, "/orders/{order_id}/items/{id}": {"get": \(get)},
                 "/orders/{order_id}.pdf": {"get": \(get)}}
                """
        )
    }

    static func route(_ lines: String...) -> String {
        """
        extension Shop.Orders.List: HTTP.Operation {
            @HTTP.Route<Input>.Builder
            public static var route: HTTP.Route<Input> {
        \(lines.map { "        \($0)\n" }.joined())    }
        }
        """
    }
}

extension `OpenAPI.Generator.Coverage Tests` {

    @Test
    func `an operation whose address is an argument is found where the contracts stand in several modules`() throws {
        let get = Shop.operation()
        let output = try Shop.output(
            paths: """
                {"/orders": {"get": \(get)}, "/orders/{id}/notes": {"get": \(get)}, "/items": {"get": \(get)},
                 "/shops/replay": {"get": {"x-address": "url", "responses": {"200": {"description": ""}}}}}
                """
        )
        let modules = output.modules(files: 60, types: 1_000_000, contracts: 7_000)
        #expect(modules.count > 2)
        #expect(OpenAPI.Generator.Coverage(output, sources: modules.flatMap { $0.files.map(\.element) }).isComplete)
    }

    @Test
    func `the generated files cover all that has words`() throws {
        let output = try Self.output()
        let coverage = OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element))
        #expect(coverage.missing == ["GET /orders/{order_id}.pdf"])
        #expect(coverage.gaps == output.gaps)
        #expect(coverage.foreign.isEmpty)
        #expect(coverage.unread.isEmpty)
        #expect(!coverage.isComplete)
    }

    @Test
    func `an operation that the root leaves out is a gap, so the package does not cover the description`() throws {
        let get = Shop.operation()
        let output = try Shop.output(
            paths: #"{"/v1/orders": {"get": \#(get)}, "/service_information": {"get": \#(get)}}"#,
            profile: .init(namespace: "Shop", root: try #require(OpenAPI.Path("/v1")))
        )
        #expect(output.gaps == [.init(operation: "GET /service_information", kind: .outside)])
        let coverage = OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element))
        #expect(coverage.missing.isEmpty)
        #expect(coverage.gaps == output.gaps)
        #expect(!coverage.isComplete)
    }

    @Test
    func `a list minimum broken over lines is no part of the address`() throws {
        let coverage = OpenAPI.Generator.Coverage(
            try Self.output(),
            sources: [Self.route(".get", "\"orders\"", "HTTP.Query.form(Shop.Page.self).minimum(1, \"ids\") {", "    $0.ids?.elements.count", "}")]
        )
        #expect(!coverage.missing.contains("GET /orders"))
        #expect(coverage.unread.isEmpty)
    }

    @Test
    func `the name a call is signed with is no part of its address`() throws {
        let signed = "HTTP.Header.Exact<HTTP.Router.Request>(.init(unchecked: \"x-amz-signing-name\"), .init(unchecked: \"other\"))"
        let coverage = OpenAPI.Generator.Coverage(try Self.output(), sources: [Self.route(".get", "\"orders\"", signed)])
        #expect(!coverage.missing.contains("GET /orders"))
        #expect(coverage.foreign.isEmpty)
    }

    @Test
    func `routes written by hand are compared by method and path, whatever they call a parameter`() throws {
        let coverage = OpenAPI.Generator.Coverage(
            try Self.output(),
            sources: [
                Self.route(".get", "\"orders\"", "HTTP.Query.form(Shop.Page.self)"),
                Self.route(".get", "\"orders\"", "\\.order", "HTTP.Segment(\"items\")", "\\.item"),
                Self.route(".get", "\"orders\"", "HTTP.Segment.Value<String>(ending: \".pdf\")"),
                Self.route(".delete", "\"orders\"", "\\.id"),
                Self.route(".get", "\"shops\"", "Shop.Address.Part()"),
            ]
        )
        #expect(coverage.missing == ["POST /orders"])
        #expect(coverage.foreign == ["DELETE /orders/{id}"])
        #expect(coverage.unread == ["GET /shops/Shop.Address.Part()"])
    }

    @Test
    func `a package is complete when it has each operation and each has its models`() throws {
        let output = try Shop.output(paths: #"{"/orders": {"get": \#(Shop.operation())}}"#)
        #expect(OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element)).isComplete)
        #expect(OpenAPI.Generator.Coverage(output, sources: []).description == "missing: GET /orders")
    }

    @Test
    func `the root below a server's base path is covered`() throws {
        let output = try Shop.output(paths: #"{"/": {"servers": [{"url": "/v1"}], "get": \#(Shop.operation())}}"#)
        #expect(OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element)).isComplete)
    }

    @Test
    func `a list that a delete sends is a list, also where raw text is offered beside it`() throws {
        let list = #"{"schema": {"type": "array", "items": {"type": "string"}}}"#
        let output = try Shop.output(
            paths: #"{"/orders": {"delete": {"requestBody": {"content": {"application/yaml": \#(list), "application/json": \#(list)}}, "responses": {"200": {"description": ""}}}}}"#
        )
        let written = output.contracts.map(\.element).joined()
        #expect(written.contains("_ request: [String]") || written.contains("_ request: [Swift.String]"))
        #expect(!written.contains("_ request: [Byte]"))
    }

    @Test
    func `a body and a reply without a model are listed`() throws {
        let output = try Shop.output(
            paths: """
                {"/files": {"post": {"requestBody": {"content": {"application/xml": {}}},
                                     "responses": {"200": {"description": "", "content": {"application/xml": {}}}}}}}
                """
        )
        let coverage = OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element))
        #expect(!coverage.isComplete)
        #expect(
            coverage.description == """
                body without a model: POST /files (application/xml)
                reply without a model: POST /files (application/xml)
                """
        )
    }

    @Test
    func `each method the description has is named when it is left out`() throws {
        let operation = Shop.operation()
        let output = try Shop.output(
            paths: """
                {"/orders": {"get": \(operation), "put": \(operation), "post": \(operation), "delete": \(operation),
                             "options": \(operation), "head": \(operation), "patch": \(operation), "trace": \(operation)}}
                """
        )
        #expect(
            OpenAPI.Generator.Coverage(output, sources: []).missing.sorted() == [
                "DELETE /orders", "GET /orders", "HEAD /orders", "OPTIONS /orders", "PATCH /orders", "POST /orders",
                "PUT /orders", "TRACE /orders",
            ]
        )
        #expect(OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element)).isComplete)
    }

    @Test
    func `a part of a route that takes several lines is read as one`() throws {
        let output = try Shop.output(paths: #"{"/orders": {"put": \#(Shop.operation())}}"#)
        let route = """
            extension Shop.API.Orders.Replace: HTTP.Acknowledged {
                public static var route: HTTP.Route<Input> {
                    .put
                    "orders"
                    HTTP.Body.Coded(
                        HTTP.Body.XML(Shop.Order.markup, as: XML.Tag("Order(s"))
                    )
                }
            }
            """
        #expect(OpenAPI.Generator.Coverage(output, sources: [route]).description.isEmpty)
    }
}

extension `OpenAPI.Generator.Coverage Tests` {

    @Test
    func `a record of headers that two sources declare holds the names of both`() throws {
        let asked = ["x-a", "x-b"].map { #"{"name": "\#($0)", "in": "header", "required": true, "schema": {"type": "string"}}"# }
        let get = Shop.operation(reply: nil, "\"parameters\": [\(asked.joined(separator: ", "))], ")
        let output = try Shop.output(paths: #"{"/orders": {"get": \#(get)}}"#)
        let declared = ["x-a", "x-b"].map { name in
            "extension Shop.Signed {\n    public static var names: [String] { [\"\(name)\"] }\n}"
        }
        let route = Self.route(".get", "\"orders\"", "HTTP.Header.record(Shop.Signed.self)")
        let coverage = OpenAPI.Generator.Coverage(output, sources: declared + [route])

        #expect(coverage.headers.isEmpty)
    }

    @Test
    func `the description names a path that was not read`() throws {
        let coverage = OpenAPI.Generator.Coverage(
            try Self.output(),
            sources: [Self.route(".get", "\"shops\"", "Shop.Address.Part()")]
        )

        #expect(coverage.description.contains("path not read: GET /shops/Shop.Address.Part()"))
    }
}

extension `OpenAPI.Generator.Coverage Tests` {

    @Test
    func `the description says each kind of difference on a line of its own`() throws {
        let asked = #""parameters": [{"name": "x-a", "in": "header", "required": true, "schema": {"type": "string"}}], "#
        let reply = #"{"200": {"description": "", "headers": {"x-b": {"required": true, "schema": {"type": "string"}}}}}"#
        let output = try Shop.output(paths: #"{"/orders": {"get": {\#(asked)"responses": \#(reply)}}, "/items": {"get": \#(Shop.operation())}}"#)
        let coverage = OpenAPI.Generator.Coverage(
            output,
            sources: [Self.route(".get", "\"orders\"", "HTTP.Header.record(Shop.Gone.self)", "HTTP.Header.reply(Shop.Gone.self)"), Self.route(".put", "\"orders\"")]
        )

        #expect(
            coverage.description.split(separator: "\n") == [
                "missing: GET /items", "header missing: GET /orders x-a", "reply header missing: GET /orders x-b", "not in the description: PUT /orders",
            ]
        )
    }

    @Test
    func `a query that the description fixes joins the one its path has`() throws {
        let fixed = #""parameters": [{"name": "mode", "in": "query", "required": true, "schema": {"const": "all"}}], "#
        let output = try Shop.output(paths: #"{"/orders?part=list": {"get": \#(Shop.operation(reply: nil, fixed))}}"#)

        #expect(OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element)).isComplete)
        #expect(OpenAPI.Generator.Coverage(output, sources: [Self.route(".get", "\"orders\"", "HTTP.Query.Pair(\"part\", \"list\")")]).missing.count == 1)
    }

    @Test
    func `a gap says what is missing and where`() {
        let said = [
            (OpenAPI.Generator.Gap.Kind.path, "path without words: GET /a"), (.outside, "path outside the profile's root and not named in its outside: GET /a"),
            (.body("a/b"), "body without a model: GET /a (a/b)"), (.reply("a/b"), "reply without a model: GET /a (a/b)"),
            (.header("x", media: "a/b"), "header without a type: GET /a x (a/b)"), (.replied("x", media: "a/b"), "reply header without a type: GET /a x (a/b)"),
            (.stream("a/b"), "stream without a type: GET /a (a/b)"), (.property("b.c"), "property without a type: GET /a b.c"),
        ]
        for (kind, text) in said { #expect(OpenAPI.Generator.Gap(operation: "GET /a", kind: kind).description == text) }
    }
}

extension `OpenAPI.Generator.Coverage Tests` {

    @Test
    func `the headers of a reply count where a record declares them`() throws {
        let reply = #"{"200": {"description": "", "headers": {"x-b": {"required": true, "schema": {"type": "string"}}}}}"#
        let output = try Shop.output(paths: #"{"/orders": {"get": {"responses": \#(reply)}}}"#)
        let route = Self.route(".get", "\"orders\"") + "\nlet reply = HTTP.Header.reply(Shop.Told.self)\n"
        let told = "extension Shop.Told {\n    public static var names: [String] { [\"x-b\"] }\n}"

        #expect(OpenAPI.Generator.Coverage(output, sources: [route]).replies == ["GET /orders x-b"])
        #expect(OpenAPI.Generator.Coverage(output, sources: [route, told]).isComplete)
    }
}

extension `OpenAPI.Generator.Coverage Tests` {

    @Test
    func `only the names and the prefixes of a record are headers of its call`() throws {
        let asked =
            #""parameters": [{"name": "x-a", "in": "header", "schema": {"type": "string"}}, {"name": "x-m-*", "in": "header", "schema": {"type": "object", "additionalProperties": {"type": "string"}}}], "#
        let output = try Shop.output(paths: #"{"/orders": {"get": \#(Shop.operation(reply: nil, asked))}}"#)
        let route = Self.route(".get", "\"orders\"", "HTTP.Header.record(Shop.Asked.self)")
        let headers = { (record: String) in OpenAPI.Generator.Coverage(output, sources: [route, "extension Shop.Asked {\n\(record)}\n"]).headers }
        let names = "    public static var names: [String] { [\"x-a\"] }\n"
        let prefixes = "    public static var prefixes: [String] {\n        [\"x-m-\"]\n    }\n"

        #expect(OpenAPI.Generator.Coverage(output, sources: Shop.all(output)).isComplete)
        #expect(headers(names + prefixes).isEmpty)
        #expect(headers(names + "    public static var prefixes: [String] { [\"x-m-\"] }\n").isEmpty)
        #expect(headers(names) == ["GET /orders x-m-*"])
        #expect(headers(prefixes) == ["GET /orders x-a"])
        #expect(headers(prefixes + "    public static var names: [String] { [] }\n    public static var lists: [String] { [\"x-a\"] }\n") == ["GET /orders x-a"])
        #expect(headers(prefixes + "    public static var names: [String] { [] }\n    public init(a: String = \"x-a\") {}\n") == ["GET /orders x-a"])
    }
}
