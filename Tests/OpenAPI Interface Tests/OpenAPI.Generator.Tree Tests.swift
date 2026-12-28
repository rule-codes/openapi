import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Tree Tests` {}

extension `OpenAPI.Generator.Tree Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    static func put(_ name: String, _ parameters: String...) -> String {
        #"{"put": {"operationId": "\#(name)", "parameters": [\#(parameters.joined(separator: ", "))], "responses": {"200": {"description": ""}}}}"#
    }

    static let source = #"{"name": "X-Source", "in": "header", "required": true, "schema": {"type": "string"}}"#

    static let paths = ##"{"/box?comp=block#stage": \##(put("stage")), "/box?comp=block#stageFromUrl": \##(put("stageFromUrl", source))}"##

    @Test
    func `operations that only a mark tells apart are each counted, by name and address`() throws {
        let output = try Shop.output(paths: Self.paths)
        let sources = Shop.all(output)
        #expect(output.record.operations["PUT /box?comp=block#stage"] == "box.stage()")
        #expect(OpenAPI.Generator.Coverage(output, sources: sources).isComplete)
        #expect(OpenAPI.Generator.Coverage(output, sources: sources).foreign.isEmpty)

        let unnamed = sources.map { $0.replacing(".Box.StageFromUrl: HTTP", with: ".Box.Other: HTTP") }
        #expect(OpenAPI.Generator.Coverage(output, sources: unnamed).missing == ["PUT /box?comp=block#stageFromUrl"])
        let moved = sources.map { $0.replacing(#"HTTP.Query.Pair("comp", "block")"#, with: #"HTTP.Query.Pair("comp", "page")"#) }
        #expect(OpenAPI.Generator.Coverage(output, sources: moved).missing.count == 2)
    }

    @Test
    func `of the operations at one address the one that asks for more is tried first`() throws {
        let text = Shop.all(try Shop.output(paths: Self.paths)).joined()
        let more = try #require(text.firstRange(of: "func stageFromUrl("))
        let less = try #require(text.firstRange(of: "func stage("))
        #expect(more.lowerBound < less.lowerBound)
    }

    @Test
    func `an address whose fixed query holds another's is tried first, and before both the one that asks for a media type`() throws {
        let columns = #"{"get": {"operationId": "columns", "responses": {"200": {"description": "", "content": {"application/vnd.arrow": {"schema": {"type": "string", "format": "binary"}}}}}}}"#
        let get = { (name: String) in #"{"get": {"operationId": "\#(name)", "responses": {"200": {"description": ""}}}}"# }
        let paths = ##"{"/box?of=box": \##(get("look")), "/box?of=box&comp=list#rows": \##(get("rows")), "/box?of=box&comp=list#columns": \##(columns)}"##
        let text = Shop.all(try Shop.output(paths: paths)).joined()
        let places = try ["func columns(", "func rows(", "func getOfBox("].map { try #require(text.firstRange(of: $0)).lowerBound }
        #expect(places == places.sorted())
    }

    @Test
    func `a multipart body that only its media type describes is sent as bytes of the type the caller names`() throws {
        let batch = #"""
            {"post": {"requestBody": {"required": true, "content": {"multipart/mixed": {"schema": {"type": "string", "format": "binary"}}}},
             "responses": {"202": {"description": ""}}}}
            """#
        let output = try Shop.output(paths: #"{"/batch": \#(batch)}"#)
        #expect(output.gaps.isEmpty)
        #expect(Shop.all(output).joined().contains("HTTP.Body.Media.Coder()"))
    }

    @Test
    func `the elements beside an element's attributes are kept, by name`() throws {
        let labels = #"{"type": "object", "properties": {"Sealed": {"type": "string", "xml": {"attribute": true}}}, "additionalProperties": {"type": "string"}}"#
        let reply = `OpenAPI.Generator.Markup Tests`.operation(reply: ##"{"$ref": "#/components/schemas/Labels"}"##)
        let output = try Shop.output(paths: #"{"/labels": {"get": \#(reply)}}"#, schemas: #"{"Labels": \#(labels)}"#)
        let text = try #require(output.types["Types.Labels"])
        #expect(text.contains("public var additional: [String: String]\n"))
        #expect(text.contains("additional: try XML.Coder.dictionary(String.markup).read(xml)"))
        #expect(text.contains("try XML.Coder.dictionary(String.markup).write(value.additional, &xml)"))
    }

    @Test
    func `a record of a description that speaks XML alone is XML`() throws {
        let refusal = ##"{"description": "", "content": {"application/xml": {"schema": {"$ref": "#/components/schemas/Refusal"}}}}"##
        let paths = #"{"/box": {"get": {"responses": {"200": {"description": ""}, "default": \#(refusal)}}}}"#
        let schemas = #"{"Refusal": {"type": "object", "properties": {"Code": {"type": "string"}}}}"#
        let output = try Shop.output(paths: paths, schemas: schemas, profile: .init(namespace: "Shop", records: ["Refusal"]))
        let text = try #require(output.types["Types.RefusalValue"] ?? output.types["Types.Refusal"])
        #expect(text.contains("public struct Refusal: Hashable, Sendable, XML.Coded {"))
    }
}
