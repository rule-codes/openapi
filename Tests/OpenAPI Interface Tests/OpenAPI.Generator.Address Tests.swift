import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Address Tests` {}

extension `OpenAPI.Generator.Address Tests` {

    static func call(_ identifier: String, _ parameter: String, body: String) -> String {
        """
        {"operationId": "\(identifier)", "parameters": [\(parameter)], "responses": {},
         "requestBody": {"content": {"application/x-amz-json-1.0": {"schema": \(body)}}}}
        """
    }

    static func target(_ name: String) -> String {
        #"{"name": "X-Amz-Target", "in": "header", "required": true, "schema": {"type": "string", "const": "\#(name)"}}"#
    }

    static func text(_ output: OpenAPI.Generator.Output) -> String {
        (output.types.map(\.element) + output.contracts.map(\.element)).joined()
    }
}

extension `OpenAPI.Generator.Address Tests` {

    @Test
    func `operations at one address are told apart by the header their fragment names, and take their identifiers as names`() throws {
        let get = Self.call("GetItem", Self.target("Shop.GetItem"), body: #"{"type": "object", "properties": {"Key": {"type": "string"}}}"#)
        let limits = Self.call("DescribeLimits", Self.target("Shop.DescribeLimits"), body: #"{"type": "object", "additionalProperties": false}"#)
        let output = try `OpenAPI Interface Tests`.output(
            paths: """
                {"/#X-Amz-Target=Shop.GetItem": {"post": \(get)}, "/#X-Amz-Target=Shop.DescribeLimits": {"post": \(limits)}}
                """
        )
        let text = Self.text(output)

        #expect(output.record.operations["POST /#X-Amz-Target=Shop.GetItem"] == "getItem(_:)")
        #expect(text.contains("public func getItem(key: String? = nil)"))
        #expect(text.contains("public func describeLimits() async"))
        #expect(
            text.contains(
                """
                        .post
                        HTTP.Header.Exact<HTTP.Router.Request>(.init(unchecked: "X-Amz-Target"), .init(unchecked: "Shop.GetItem"))
                        HTTP.Body.json(Shop.API.Request.GetItem.self, type: "application", subtype: "x-amz-json-1.0")

                """
            )
        )
        #expect(!text.contains("HTTP.Header.Record"))
        #expect(output.contracts["API"]?.contains("\nimport HTTP_Router\n") == true)
        let coverage = OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element))
        #expect(coverage.isComplete)
        #expect(coverage.foreign.isEmpty)
    }

    @Test
    func `an operation whose description says that it lists is named so`() throws {
        let get = #"{"x-lists": true, "responses": {}}"#
        let output = try `OpenAPI Interface Tests`.output(paths: #"{"/layers": {"get": \#(get)}}"#)
        #expect(output.record.operations["GET /layers"] == "layers.list()")
    }

    @Test
    func `an operation whose description says that it does not list is named get, though its reply is an array`() throws {
        let get = #"""
            {"x-lists": false, "responses": {"200": {"description": "", "content": {"application/json": {"schema":
             {"type": "array", "items": {"type": "string"}}}}}}}
            """#
        let output = try `OpenAPI Interface Tests`.output(paths: #"{"/layers": {"get": \#(get)}}"#)
        #expect(output.record.operations["GET /layers"] == "layers.get()")
    }

    @Test
    func `members that each allow one key are cases named by their keys`() throws {
        let value = """
            {"oneOf": [
             {"type": "object", "properties": {"SS": {"type": "string"}}, "required": ["SS"], "additionalProperties": false},
             {"type": "object", "properties": {"B": {"type": "string", "format": "byte"}}, "required": ["B"], "additionalProperties": false},
             {"type": "object", "properties": {"L": {"type": "array", "items": {"$ref": "#/components/schemas/Value"}}},
              "required": ["L"], "additionalProperties": false}]}
            """
        let output = try `OpenAPI Interface Tests`.output(
            paths: ##"{"/value": {"get": \##(`OpenAPI Interface Tests`.operation(reply: ##"{"$ref": "#/components/schemas/Value"}"##))}}"##,
            schemas: #"{"Value": \#(value)}"#
        )
        let text = try #require(output.types["Types.Value"])
        #expect(text.contains("import JSON_IETF_RFC_4648\n"))
        #expect(text.contains("indirect case ss(String)"))
        #expect(text.contains("indirect case l([Shop.Value])"))
        #expect(text.contains(#"if Shop.has(json, ["SS"]) { return .ss(try String.coder.parse(json: json["SS"])) }"#))
        #expect(text.contains(#"case .ss(let value): .object([("SS", try String.coder.json(value))])"#))
    }
}

extension `OpenAPI.Generator.Address Tests` {

    @Test
    func `a query parameter that the path already fixes is no argument of the call`() throws {
        let get = #"{"parameters": [{"name": "kind", "in": "query", "schema": {"type": "string"}}], "responses": {}}"#
        let output = try `OpenAPI Interface Tests`.output(paths: #"{"/items?kind=a": {"get": \#(get)}}"#)
        let text = Self.text(output)

        #expect(text.contains(#"HTTP.Query.Pair("kind", "a")"#))
        #expect(!text.contains("var kind"))
    }
}
