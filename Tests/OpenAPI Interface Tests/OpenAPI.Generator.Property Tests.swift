import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Property Tests` {}

extension `OpenAPI.Generator.Property Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    static func post(_ schema: String) -> String {
        #"{"/notifications": {"post": {"requestBody": {"content": {"application/json": {"schema": \#(schema)}}}, "responses": {}}}}"#
    }
}

extension `OpenAPI.Generator.Property Tests` {

    @Test
    func `the properties of each object a part may be are written, and required only if each requires it`() throws {
        let body = ##"{"allOf": [{"$ref": "#/components/schemas/Target"}, {"$ref": "#/components/schemas/Message"}]}"##
        let schemas = ##"""
            {"Target": {"anyOf": [{"$ref": "#/components/schemas/Segments"}, {"$ref": "#/components/schemas/Aliases"}]},
             "Segments": {"type": "object", "required": ["app", "segments"], "properties": {
              "app": {"type": "string"}, "segments": {"type": "array", "items": {"type": "string"}},
              "channel": {"type": "string", "enum": ["push", "email"]}}},
             "Aliases": {"type": "object", "required": ["app"], "properties": {
              "app": {"type": "string"}, "aliases": {"type": "array", "items": {"type": "string"}},
              "channel": {"type": "string", "enum": ["email", "sms"]}}},
             "Message": {"type": "object", "properties": {"text": {"type": "string"}}}}
            """##
        let output = try Shop.output(paths: Self.post(body), schemas: schemas)
        let text = Shop.all(output).joined()

        #expect(text.contains("public var app: String\n"))
        #expect(text.contains("public var segments: [String]?"))
        #expect(text.contains("public var aliases: [String]?"))
        #expect(text.contains("public var text: String?"))
        #expect(text.contains("case push"))
        #expect(text.contains("case sms"))
        #expect(output.gaps.isEmpty)
    }

    @Test
    func `an object that two parts both describe has the properties of each`() throws {
        let body = ##"{"allOf": [{"$ref": "#/components/schemas/Extra"}, {"$ref": "#/components/schemas/Base"}]}"##
        let schemas = ##"""
            {"Extra": {"type": "object", "properties": {"detail": {"type": "object", "properties": {"count": {"type": "integer"}}}}},
             "Base": {"type": "object", "properties": {"detail": {"type": "object", "properties": {"label": {"type": "string"}}}}}}
            """##
        let output = try Shop.output(paths: Self.post(body), schemas: schemas)
        let text = Shop.all(output).joined()

        #expect(text.contains("public var count: Int64?"))
        #expect(text.contains("public var label: String?"))
        #expect(output.gaps.isEmpty)
    }

    @Test
    func `a later part that says more of a property without its type adds to it`() throws {
        let body = ##"""
            {"allOf": [
             {"type": "object", "properties": {"path": {"type": "object", "properties": {
               "kind": {"type": "string"},
               "sets": {"type": "array", "items": {"type": "object", "properties": {"id": {"type": "string"}}}}}}}},
             {"type": "object", "properties": {"path": {"properties": {
               "kind": {"description": "the kind"},
               "sets": {"items": {"properties": {"rank": {"type": "integer"}}}}}}}},
             {"type": "object", "properties": {"path": {"allOf": [{"type": "object", "properties": {"moved": {"type": "boolean"}}}]}}}]}
            """##
        let output = try Shop.output(paths: Self.post(body))
        let text = Shop.all(output).joined()

        #expect(text.contains("public var kind: String?"))
        #expect(text.contains("public var id: String?"))
        #expect(text.contains("public var rank: Int64?"))
        #expect(text.contains("public var moved: Bool?"))
        #expect(output.gaps.map { "\($0)" } == [])
    }

    @Test(arguments: [
        ##"{"type": "object", "additionalProperties": {"oneOf": [{"type": "number"}, {"$ref": "#/components/schemas/Tree"}]}}"##,
        ##"{"type": "array", "items": {"oneOf": [{"type": "number"}, {"$ref": "#/components/schemas/Tree"}]}}"##,
    ])
    func `a map or a list that holds itself gives what it holds of itself as JSON`(schema: String) throws {
        let body = ##"{"$ref": "#/components/schemas/Tree"}"##
        let output = try Shop.output(paths: Self.post(body), schemas: #"{"Tree": \#(schema)}"#)
        let text = Shop.all(output).joined()

        #expect(text.contains("(JSON)"))
        #expect(output.gaps.isEmpty)
    }

    @Test(arguments: [
        ("ARN", "arn"), ("ID", "id"), ("IPAM", "ipam"), ("TLSInfo", "tlsInfo"), ("IPv4Address", "ipv4Address"),
        ("ExecIDs", "execIds"), ("ContainerID", "containerId"), ("Name", "name"), ("container_id", "containerId"),
    ])
    func `a run of capitals in a property is one word, as in a case`(word: String, name: String) throws {
        let property = #"{"type": "object", "properties": {"\#(word)": {"type": "string"}}}"#
        let choice = #"{"type": "object", "properties": {"kind": {"type": "string", "enum": ["\#(word)", "z"]}}}"#
        let written = Shop.all(try Shop.output(paths: Self.post(property))).joined()
        let cases = Shop.all(try Shop.output(paths: Self.post(choice))).joined()

        #expect(written.contains("public var \(name): String?\n"))
        #expect(cases.contains("case \(name) = \"\(word)\"\n") || cases.contains("case \(name)\n"))
    }

    @Test
    func `of two words that give one property, the one spelled so keeps the name`() throws {
        let body = #"{"type": "object", "properties": {"ID": {"type": "string"}, "id": {"type": "string"}}}"#
        let text = Shop.all(try Shop.output(paths: Self.post(body))).joined()

        #expect(text.contains("@Named(\"ID\")\n        public var id2: String?\n        public var id: String?\n"))
    }

    @Test
    func `the type of a property is named by the name the profile gives it`() throws {
        let body = #"{"type": "object", "properties": {"x-shop-kind": {"type": "string", "enum": ["a", "b"]}}}"#
        let output = try `OpenAPI Interface Tests`.output(
            paths: "{\"/orders\": {\"get\": \(`OpenAPI Interface Tests`.operation(reply: body))}}",
            profile: .init(namespace: "Shop", properties: ["x-shop-kind": "kind"])
        )
        #expect(output.record.nested.contains { $0.hasSuffix(".Kind") })
        #expect(!output.record.nested.contains { $0.hasSuffix(".XShopKind") })
    }

    @Test
    func `a property has the name the profile gives the vendor's word, and keeps that word`() throws {
        let body = #"{"type": "object", "properties": {"ARN": {"type": "string"}, "Name": {"type": "string"}}}"#
        let profile = try OpenAPI.Generator.Profile(try `OpenAPI.Generator.Profile Tests`.value(#"{"namespace": "Shop", "properties": {"ARN": "resource"}}"#))
        let output = try Shop.output(paths: Self.post(body), profile: profile)
        let text = Shop.all(output).joined()

        #expect(text.contains("@Named(\"ARN\")\n        public var resource: String?"))
        #expect(OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element)).isComplete)
    }

    @Test(arguments: [
        (["ARN": "Arn"] as OpenAPI.Map<String>, "properties ARN: the name is not a Swift name in the generator's form"),
        (["Gone": "gone"] as OpenAPI.Map<String>, "properties Gone: nothing the generator writes has this entry"),
    ])
    func `a name that fits no property is refused`(properties: OpenAPI.Map<String>, refusal: String) throws {
        let body = #"{"type": "object", "properties": {"ARN": {"type": "string"}}}"#
        let error = #expect(throws: OpenAPI.Generator.Error.self) {
            try Shop.output(paths: Self.post(body), profile: .init(namespace: "Shop", properties: properties))
        }
        guard case .profile(let refusals)? = error else {
            Issue.record("the profile was not refused")
            return
        }
        #expect(refusals.map(\.description) == [refusal])
    }

    @Test
    func `the choices of two parts are both written`() throws {
        let body = """
            {"allOf": [{"anyOf": [{"type": "object", "properties": {"first": {"type": "string"}}}]},
                       {"oneOf": [{"type": "object", "properties": {"second": {"type": "string"}}}]}]}
            """
        let output = try Shop.output(paths: Self.post(body))
        let text = Shop.all(output).joined()

        #expect(text.contains("public var first: String?"))
        #expect(text.contains("public var second: String?"))
        #expect(output.gaps.isEmpty)
    }

    @Test
    func `a property that no written type holds is named as missing`() throws {
        let body = """
            {"type": "object", "properties": {"labels": {"type": "string", "properties": {"de": {"type": "string"}}}}}
            """
        let output = try Shop.output(paths: Self.post(body))
        let coverage = OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element))

        #expect(coverage.description == "property without a type: POST /notifications request.labels.de")
        #expect(!coverage.isComplete)
    }

    private static func held(_ word: String) -> String {
        #"{"schema": {"type": "object", "properties": {"labels": {"type": "string", "properties": {"\#(word)": {"type": "string"}}}}}}"#
    }

    private static func gaps(_ call: String) throws -> [String] { try Shop.output(paths: #"{"/items": \#(call)}"#).gaps.map(\.description) }

    @Test
    func `a property without a type is named by its place in the call`() throws {
        let parameters = #"{"name": "a", "in": "query", "content": {"application/json": \#(Self.held("q"))}}, {"name": "X-A", "in": "header", "content": {"application/json": \#(Self.held("h"))}}"#
        let replies = """
            "200": {"description": "", "headers": {"X-B": {"content": {"application/json": \(Self.held("r"))}}},
                    "content": {"text/event-stream": \(Self.held("s")), "application/json": \(Self.held("one"))}},
            "201": {"description": "", "content": {"application/json": \(Self.held("two"))}},
            "202": {"description": "", "content": {"application/json": \(Self.held("one"))}}
            """
        let places = [
            "query.a.labels.q", "header.X-A.labels.h", "reply header.X-B.labels.r", "reply.labels.one", "stream.labels.s", "reply 201.labels.two",
        ]

        #expect(
            try Self.gaps(#"{"get": {"parameters": [\#(parameters)], "responses": {\#(replies)}}}"#)
                == places.map { "property without a type: GET /items \($0)" }
        )
    }

    @Test(arguments: [
        ("application/json", ""), ("application/x-www-form-urlencoded", ""), ("application/x-www-form-urlencoded", #", "x-style": "dotted""#),
        ("multipart/form-data", ""), ("application/xml", ""),
    ])
    func `a property of a body without a type is named in each format`(type: String, style: String) throws {
        let schema = Self.held("de").replacing(#"{"type": "object""#, with: #"{"xml": {"name": "Item"}, "type": "object""#)
        let body = #"{"required": true, "content": {"\#(type)": {\#(schema.dropFirst().dropLast())\#(style)}}}"#

        #expect(try Self.gaps(#"{"post": {"requestBody": \#(body), "responses": {}}}"#) == ["property without a type: POST /items request.labels.de"])
    }

    @Test(arguments: [
        ("application/json", #"{"type": "array", "items": \#(object)}"#, "request[].labels.de"),
        ("multipart/related", #"{"type": "object", "properties": {"meta": \#(object), "media": {"type": "string", "format": "binary"}}}"#, "request.labels.de"),
    ])
    func `a property of a value or of a root part without a type is named`(type: String, schema: String, place: String) throws {
        let body = #"{"required": true, "content": {"\#(type)": {"schema": \#(schema)}}}"#

        #expect(try Self.gaps(#"{"post": {"requestBody": \#(body), "responses": {}}}"#) == ["property without a type: POST /items \(place)"])
    }

    private static let object = #"{"type": "object", "properties": {"labels": {"type": "string", "properties": {"de": {"type": "string"}}}}}"#

    @Test
    func `a required property that wraps one schema which may be null is optional`() throws {
        let body = ##"{"type": "object", "required": ["decision"], "properties": {"decision": {"deprecated": true, "allOf": [{"$ref": "#/components/schemas/Decision"}]}}}"##
        let schemas = #"{"Decision": {"type": "string", "nullable": true, "enum": ["yes", "no", null]}}"#
        let text = Shop.all(try Shop.output(paths: Self.post(body), schemas: schemas)).joined()

        #expect(text.contains("public var decision: Shop.API.Notifications.Request.Create.Decision?"))
    }
    @Test(arguments: [("application/json", "[String: String?]"), ("application/x-www-form-urlencoded", "[String: String]")])
    func `a value of a map that may be null is optional where the coding has a null`(type: String, map: String) throws {
        let schema = #"{"type": "object", "required": ["labels"], "properties": {"labels": {"type": "object", "additionalProperties": {"type": "string", "nullable": true}}}}"#
        let body = #"{"required": true, "content": {"\#(type)": {"schema": \#(schema)}}}"#
        let text = Shop.all(try Shop.output(paths: #"{"/items": {"post": {"requestBody": \#(body), "responses": {}}}}"#)).joined()

        #expect(text.contains("public var labels: \(map)\n"))
    }
}
