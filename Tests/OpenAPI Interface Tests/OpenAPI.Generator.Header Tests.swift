import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Header Tests` {}

extension `OpenAPI.Generator.Header Tests` {

    static func header(_ name: String, required: Bool = false, _ schema: String = #"{"type": "string"}"#) -> String {
        #"{"name": "\#(name)", "in": "header", "required": \#(required), "schema": \#(schema)}"#
    }

    static func output(
        parameters: [String],
        omitted: [String] = [],
        body: String = ""
    ) throws -> OpenAPI.Generator.Output {
        try `OpenAPI Interface Tests`.output(
            paths: #"{"/publish": {"post": {\#(body)"parameters": [\#(parameters.joined(separator: ", "))], "responses": {}}}}"#,
            profile: .init(namespace: "Shop", omitted: omitted)
        )
    }

    static func text(_ output: OpenAPI.Generator.Output) -> String {
        (output.types.map(\.element) + output.contracts.map(\.element)).joined()
    }
}

extension `OpenAPI.Generator.Header Tests` {

    @Test
    func `a header parameter is a field of the call, required where the description says so`() throws {
        let output = try Self.output(parameters: [
            Self.header("Upstash-Cron", required: true),
            Self.header("Upstash-Retries", #"{"type": "integer"}"#),
            Self.header("Upstash-Tags", #"{"type": "array", "items": {"type": "string"}}"#),
        ])
        let text = Self.text(output)

        #expect(output.record.operations["POST /publish"] == "publish.create(_:)")
        #expect(text.contains("public struct CreateHeaders: Hashable, Sendable, HTTP.Header.Record {"))
        #expect(text.contains("public var upstashCron: String\n"))
        #expect(text.contains("public var upstashRetries: Int64?\n"))
        #expect(text.contains(#"@Named("Upstash-Cron")"#))
        #expect(text.contains(#"public static var names: [String] { ["Upstash-Cron", "Upstash-Retries", "Upstash-Tags"] }"#))
        #expect(text.contains(#"public static var lists: [String] { ["Upstash-Tags"] }"#))
        #expect(text.contains("HTTP.Header.record(Shop.API.Publish.Request.CreateHeaders.self)"))
        #expect(text.contains("public func create(upstashCron: String, upstashRetries: Int64? = nil, upstashTags: [String]? = nil)"))
        #expect(text.contains("public import HTTP_Router_Form"))
    }

    @Test
    func `an enumeration that states x-named is one type of the headers and queries that refer to it`() throws {
        let country = ##"{"$ref": "#/components/schemas/Country"}"##
        let output = try `OpenAPI Interface Tests`.output(
            paths: ##"""
                {"/items": {"get": {"parameters": [\##(Self.header("X-Country", country))], "responses": {}}},
                 "/orders": {"get": {"parameters": [{"name": "country", "in": "query", "schema": \##(country)}], "responses": {}}}}
                """##,
            schemas: #"{"Country": {"type": "string", "enum": ["nl", "be"], "x-named": true}}"#,
            profile: .init(namespace: "Shop")
        )
        let text = Self.text(output)

        #expect(text.ranges(of: "enum CountryForm").count == 1)
        #expect(text.contains("public var xCountry: Shop.CountryForm?\n"))
        #expect(text.contains("public var country: Shop.CountryForm?\n"))
        #expect(output.record.types["Country (Form)"] == "CountryForm")
    }

    static func body(_ properties: String, required: String = "") -> String {
        #""requestBody": {"content": {"application/json": {"schema": {"type": "object", "required": [\#(required)], "properties": {\#(properties)}}}}}, "#
    }

    @Test
    func `the fields of a body and of the headers beside it are arguments of one call, the required ones first`() throws {
        let output = try Self.output(
            parameters: [Self.header("Idempotency-Key"), Self.header("Upstash-Cron", required: true)],
            body: Self.body(#""note": {"type": "string"}, "topic": {"type": "string"}"#, required: #""topic""#)
        )
        let text = Self.text(output)
        #expect(text.contains("public func create(topic: String, upstashCron: String, note: String? = nil, idempotencyKey: String? = nil) async throws(Shop.Failure)"))
        #expect(
            text.contains(
                "Shop.API.Publish.Request.CreateHeaders(upstashCron: upstashCron, idempotencyKey: idempotencyKey), Shop.API.Publish.Request.Create(topic: topic, note: note)"
            )
        )
    }

    @Test
    func `a body and headers that share a field's name stay two values of the call`() throws {
        let output = try Self.output(parameters: [Self.header("topic")], body: Self.body(#""topic": {"type": "string"}"#))
        #expect(Self.text(output).contains("public func create(_ headers: Shop.API.Publish.Request.CreateHeaders, _ request: Shop.API.Publish.Request.Create)"))
    }

    @Test(arguments: ["Accept", "Content-Type", "authorization"])
    func `a header that the media type or the authentication says is ignored`(name: String) throws {
        let output = try Self.output(parameters: [Self.header(name, required: true)])
        #expect(!Self.text(output).contains("HTTP.Header"))
        #expect(output.headers.isEmpty)
    }

    @Test
    func `a header whose name ends in a star is the fields with its prefix`() throws {
        let output = try Self.output(parameters: [
            Self.header("Upstash-Callback"),
            Self.header("Upstash-Callback-*"),
            Self.header("Upstash-Callback-Forward-*"),
        ])
        let text = Self.text(output)

        #expect(text.contains("public var upstashCallback: String?\n"))
        #expect(text.contains("public var upstashCallbackFields: [String: String]\n"))
        #expect(text.contains("public var upstashCallbackForward: [String: String]\n"))
        #expect(
            text.contains(
                #"public static var prefixes: [String] { ["Upstash-Callback-", "Upstash-Callback-Forward-"] }"#
            )
        )
        #expect(text.contains(#"upstashCallbackForward: prefixed["Upstash-Callback-Forward-"] ?? [:]"#))
    }

    @Test(arguments: [
        ("application/vnd.shop.v2+json; charset=utf-8", true), ("application/json", false), ("application/problem+json", false),
    ])
    func `a reply in a media type of the vendor's own is asked for by that type`(type: String, asked: Bool) throws {
        let output = try `OpenAPI Interface Tests`.output(
            paths: #"{"/orders": {"get": {"responses": {"200": {"description": "", "content": {"\#(type)": {}}}}}}}"#,
            profile: .init(namespace: "Shop")
        )
        let header = #"(.accept, .init(unchecked: "application/vnd.shop.v2+json"))"#
        #expect(Self.text(output).contains(header) == asked)
    }

    @Test(arguments: [
        ("application/shop.order-v5+json", "application/shop.order-v5+json, application/json"),
        ("application/vnd.shop.v2+json", "application/vnd.shop.v2+json, application/json"),
        ("application/json", nil),
        ("application/problem+json", nil),
    ])
    func `a profile that states what it accepts asks for a dotted type by name`(type: String, sent: String?) throws {
        let profile = try OpenAPI.Generator.Profile(
            `OpenAPI.Generator.Profile Tests`.value(#"{"namespace": "Shop", "accepts": "application/json"}"#)
        )
        let output = try `OpenAPI Interface Tests`.output(
            paths: #"{"/orders": {"get": {"responses": {"200": {"description": "", "content": {"\#(type)": {}}}}}}}"#,
            profile: profile
        )

        if let sent {
            #expect(Self.text(output).contains(#"(.accept, .init(unchecked: "\#(sent)"))"#))
        } else {
            #expect(!Self.text(output).contains("(.accept,"))
        }
    }

    @Test
    func `a profile leaves a header out by its name`() throws {
        let parameters = [Self.header("Notion-Version", required: true), Self.header("CF-RAY")]
        let output = try Self.output(parameters: parameters, omitted: ["notion-version", "CF-RAY"])

        #expect(!Self.text(output).contains("HTTP.Header"))
        #expect(output.headers.isEmpty)
    }

    @Test
    func `an omitted name that no operation has is refused`() throws {
        let error = #expect(throws: OpenAPI.Generator.Error.self) {
            try Self.output(parameters: [Self.header("CF-RAY")], omitted: ["Nope"])
        }
        guard case .profile(let refusals)? = error else {
            Issue.record("expected a refused profile")
            return
        }
        #expect(refusals.map(\.description) == ["omitted Nope: nothing the generator writes has this entry"])
    }

    @Test
    func `a body offered as JSON, text and octets is bytes with their media type`() throws {
        let content = ["application/json", "text/plain", "application/octet-stream"]
            .map { #""\#($0)": {"schema": {"type": "string"}}"# }
            .joined(separator: ", ")
        let output = try Self.output(parameters: [], body: #""requestBody": {"content": {\#(content)}}, "#)
        let text = Self.text(output)

        #expect(text.contains("func create(_ request: HTTP.Body.Media)"))
        #expect(text.contains("HTTP.Body.Media.Coder()"))
        #expect(output.gaps.isEmpty)
    }

    @Test
    func `coverage lists a header that the sources do not hold and the profile does not leave out`() throws {
        let parameters = [
            Self.header("Upstash-Cron", required: true), Self.header("Upstash-Forward-*"), Self.header("CF-RAY"),
        ]
        let output = try Self.output(parameters: parameters, omitted: ["CF-RAY"])
        let written = OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element))
        #expect(written.headers.isEmpty)
        #expect(written.isComplete)

        let modules = output.modules().flatMap { $0.files.map(\.element) }
        #expect(OpenAPI.Generator.Coverage(output, sources: modules).headers.isEmpty)

        let older = try Self.output(parameters: [])
        let coverage = OpenAPI.Generator.Coverage(output, sources: older.contracts.map(\.element))
        #expect(coverage.headers == ["POST /publish Upstash-Cron", "POST /publish Upstash-Forward-*"])
        #expect(!coverage.isComplete)
        #expect(coverage.description.hasPrefix("header missing: POST /publish Upstash-Cron"))
    }

    @Test
    func `coverage reads the header parts of a route written by hand`() throws {
        let output = try Self.output(parameters: [Self.header("Upstash-Cron"), Self.header("Upstash-Forward-*")])
        let source = """
            extension Shop.Publish: HTTP.Operation {
                @HTTP.Route<Input>.Builder
                public static var route: HTTP.Route<Input> {
                    .post
                    "publish"
                    HTTP.Header.Field<HTTP.Router.Request, String>("upstash-cron")
                    HTTP.Header.Fields<HTTP.Router.Request>(prefixed: "Upstash-Forward-")
                }
            }
            """
        let coverage = OpenAPI.Generator.Coverage(output, sources: [source])
        #expect(coverage.headers.isEmpty)
        #expect(coverage.missing.isEmpty)
    }
}

extension `OpenAPI.Generator.Header Tests` {

    @Test
    func `a namespace with a dot imports its types by the module's name`() throws {
        let output = try `OpenAPI Interface Tests`.output(paths: "{}", profile: .init(namespace: "Shop.Queue"))
        let contracts = try #require(output.modules().last)

        #expect(contracts.files["Exports"] == "@_exported public import Shop_Queue_Types\n")
    }
}
