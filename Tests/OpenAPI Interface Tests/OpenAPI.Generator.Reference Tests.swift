import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Reference Tests` {}

extension `OpenAPI.Generator.Reference Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    static let schemas = ##"""
        {"Target": {"type": "object", "properties": {"name": {"type": "string"}, "inside": {"$ref": "#/components/schemas/Target"}}},
         "Form": {"type": "object", "properties": {"text": {"type": "string"}}}}
        """##

    static let form = ##"""
        {"content": {"application/x-www-form-urlencoded": {"schema": {"type": "object", "properties": {
          "target": {"$ref": "#/components/schemas/Target"}}}}}}
        """##

    static let multipart = ##"""
        {"content": {"multipart/form-data": {"schema": {"type": "object", "properties": {
          "file": {"type": "string", "format": "binary"}, "target": {"$ref": "#/components/schemas/Target"}}}}}}
        """##

    static let json = ##"""
        {"content": {"application/json": {"schema": {"type": "object", "properties": {
          "target": {"$ref": "#/components/schemas/Target"}}}}}}
        """##

    static func post(_ body: String) -> String { #"{"post": {"requestBody": \#(body), "responses": {}}}"# }
}

extension `OpenAPI.Generator.Reference Tests` {

    @Test
    func `a query and a form refer to the one form type of a named object, and a multipart body sends it as JSON`() throws {
        let search = ##"""
            {"get": {"parameters": [{"name": "target", "in": "query", "schema": {"$ref": "#/components/schemas/Target"}}],
             "responses": {}}}
            """##
        let paths = #"""
            {"/search": \#(search), "/first": \#(Self.post(Self.form)), "/second": \#(Self.post(Self.form)),
             "/upload": \#(Self.post(Self.multipart))}
            """#
        let output = try Shop.output(paths: paths, schemas: Self.schemas)
        let text = Shop.all(output).joined()

        #expect(text.ranges(of: "struct TargetForm:").count == 1)
        #expect(text.ranges(of: "public var target: Shop.TargetForm?").count == 3)
        #expect(text.ranges(of: "public var target: Shop.Encoded<Shop.Target>?").count == 2)
        #expect(text.ranges(of: "struct Target:").count == 1)
    }

    @Test
    func `a named object that contains itself refers to itself in a form and in JSON`() throws {
        let paths = #"{"/first": \#(Self.post(Self.form)), "/second": \#(Self.post(Self.json))}"#
        let output = try Shop.output(paths: paths, schemas: Self.schemas)
        let text = Shop.all(output).joined()

        #expect(text.contains("public var inside: Shop.Looped<Shop.TargetForm>?"))
        #expect(text.contains("public var inside: Shop.Indirect<Shop.Target>?"))
        #expect(!text.contains("Form.Text"))
        #expect(output.record.types["Target (Form)"] == "TargetForm")
        #expect(output.record.types["Target"] == "Target")
    }

    @Test
    func `a type whose name ends in Form does not import the module Form by itself`() throws {
        let body = ##"""
            {"content": {"application/json": {"schema": {"type": "object", "properties": {
              "form": {"$ref": "#/components/schemas/Form"}}}}}}
            """##
        let output = try Shop.output(paths: #"{"/first": \#(Self.post(body))}"#, schemas: Self.schemas)

        #expect(!Shop.all(output).joined().contains("import Form\n"))
    }
}
