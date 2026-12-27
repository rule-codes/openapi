import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Header.JSON Tests` {}

extension `OpenAPI.Generator.Header.JSON Tests` {

    static func output(media: String = "application/json", omitted: [String] = []) throws -> OpenAPI.Generator.Output {
        let argument = ##"{"name": "Shop-API-Arg", "in": "header", "required": true, "content": {"\##(media)": {"schema": {"$ref": "#/components/schemas/Argument"}}}}"##
        let result = ##""Shop-API-Result": {"required": true, "content": {"\##(media)": {"schema": {"$ref": "#/components/schemas/Result"}}}}"##
        let bytes = #""content": {"application/octet-stream": {"schema": {"type": "string", "format": "binary"}}}"#
        return try `OpenAPI Interface Tests`.output(
            paths: #"{"/download": {"post": {"parameters": [\#(argument)], "responses": {"200": {"description": "", "headers": {\#(result)}, \#(bytes)}}}}}"#,
            schemas: #"""
                {"Argument": {"type": "object", "required": ["path"], "properties": {"path": {"type": "string"}}},
                 "Result": {"type": "object", "properties": {"size": {"type": "integer"}}}}
                """#,
            profile: .init(namespace: "Shop", omitted: omitted)
        )
    }

    static func text(_ output: OpenAPI.Generator.Output) -> String {
        (output.types.map(\.element) + output.contracts.map(\.element)).joined()
    }
}

extension `OpenAPI.Generator.Header.JSON Tests` {

    @Test(arguments: ["application/json", "application/json; charset=utf-8", "application/vnd.shop+json"])
    func `a header whose content is JSON is of the type its schema names, in the request and in the reply`(media: String) throws {
        let output = try Self.output(media: media)
        let text = Self.text(output)

        #expect(text.contains("(shopApiArg: Shop.Argument) async throws(Shop.Failure) -> [Byte]"))
        #expect(text.contains("        public var shopApiArg: Shop.Argument\n"))
        #expect(text.contains("        public var shopApiArg: HTTP.Header.JSON<Shop.Argument>\n"))
        #expect(text.contains("        public var shopApiResult: Shop.Result\n"))
        #expect(text.contains("        public var shopApiResult: HTTP.Header.JSON<Shop.Result>\n"))
        #expect(output.gaps.isEmpty)
        #expect(OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element)).isComplete)
    }

    @Test(arguments: ["text/plain", "application/x-ndjson"])
    func `a header whose content is not JSON is a gap that coverage lists, and no text`(media: String) throws {
        let output = try Self.output(media: media)
        let coverage = OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element))

        #expect(!Self.text(output).contains("shopApi"))
        #expect(!coverage.isComplete)
        #expect(
            coverage.description.split(separator: "\n") == [
                "header without a type: POST /download Shop-API-Arg (\(media))",
                "reply header without a type: POST /download Shop-API-Result (\(media))",
            ]
        )
    }

    @Test
    func `a header the profile leaves out is no gap`() throws {
        let output = try Self.output(media: "text/plain", omitted: ["Shop-API-Arg", "shop-api-result"])

        #expect(output.gaps.isEmpty)
        #expect(!Self.text(output).contains("shopApi"))
    }
}
