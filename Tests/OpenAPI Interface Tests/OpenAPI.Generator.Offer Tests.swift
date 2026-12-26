import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Offer Tests` {}

extension `OpenAPI.Generator.Offer Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    static let upload = #"""
        {"/letters": {"post": {"requestBody": {"content": {"multipart/form-data": {"schema": {"type": "object", "required": ["to"], "properties": {
          "to": {"type": "string"}, "attachment": {"type": "string", "format": "binary"}}}}}}, "responses": {}}},
         "/scans": {"post": {"requestBody": {"content": {"multipart/form-data": {"schema": {"type": "object", "required": ["scan"], "properties": {
          "scan": {"type": "string", "format": "binary"}}}}}}, "responses": {}}}}
        """#

    static func post(_ schema: String) -> String {
        #"{"/rules": {"post": {"requestBody": {"content": {"application/json": {"schema": \#(schema)}}}, "responses": {}}}}"#
    }
}

extension `OpenAPI.Generator.Offer Tests` {

    @Test
    func `a package that does not ask gets no module and no other line`() throws {
        let output = try Shop.output(paths: Self.upload)

        #expect(output.arguments.isEmpty && output.left.isEmpty)
        #expect(!output.modules().contains { $0.name.hasSuffix(" Arguments") })
        #expect(!Shop.all(output).joined().contains("Offered"))
    }

    @Test
    func `an upload is offered without a file it can do without, and left out by name where it needs one`() throws {
        let output = try Shop.output(paths: Self.upload, profile: .init(namespace: "Shop", arguments: true))

        #expect(output.arguments["API.Letters"]?.contains("HTTP.Body.Multipart.Arguments(Shop.API.Letters.Request.Create.self)") == true)
        #expect(output.arguments.names == ["API.Letters"])
        #expect(output.left == ["POST /scans": "it takes a file"])
        #expect(output.contracts["API.Scans"]?.contains("Offer<Interface::Interface.Empty<Shop.API.Scans>") == true)
        #expect(output.modules().last?.name == "Shop Arguments")
    }

    @Test
    func `a value that holds others of its own type tells no shape, and one that holds them in a box does`() throws {
        let schemas = ##"""
            {"Rule": {"type": "object", "properties": {"all": {"type": "array", "items": {"$ref": "#/components/schemas/Rule"}}}},
             "Note": {"type": "object", "properties": {"reply": {"$ref": "#/components/schemas/Note"}}}}
            """##
        let written = { (name: String) throws in
            let body = ##"{"type": "object", "properties": {"held": {"$ref": "#/components/schemas/\##(name)"}}}"##
            return try Shop.output(paths: Self.post(body), schemas: schemas, profile: .init(namespace: "Shop", arguments: true)).arguments["API.Rules"] ?? ""
        }

        #expect(try written("Rule").contains(#"JSON.Member("request", JSON.Unshaped("#))
        #expect(try written("Note").contains(#"JSON.Member("request", Shop.API.Rules.Request.Create.coder"#))
    }
}
