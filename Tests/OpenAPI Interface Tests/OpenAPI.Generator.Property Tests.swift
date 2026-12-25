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
}
