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
    func `a form value that holds others of its own type is offered as it is, as a JSON value is`() throws {
        let schemas = ##"""
            {"Rule": {"type": "object", "properties": {"all": {"type": "array", "items": {"$ref": "#/components/schemas/Rule"}}}},
             "Note": {"type": "object", "properties": {"reply": {"$ref": "#/components/schemas/Note"}}}}
            """##
        let written = { (name: String, media: String) throws in
            let body = ##"{"type": "object", "properties": {"held": {"$ref": "#/components/schemas/\##(name)"}}}"##
            let paths = Self.post(body).replacing("application/json", with: media)
            return try Shop.output(paths: paths, schemas: schemas, profile: .init(namespace: "Shop", arguments: true)).arguments["API.Rules"] ?? ""
        }

        #expect(try written("Rule", "application/json").contains(#"JSON.Member("request", Shop.API.Rules.Request.Create.coder"#))
        #expect(try written("Note", "application/json").contains(#"JSON.Member("request", Shop.API.Rules.Request.Create.coder"#))
        #expect(try written("Rule", "application/x-www-form-urlencoded").contains(#"JSON.Member("request", Form.JSON("#))
    }
}

extension `OpenAPI.Generator.Offer Tests` {

    static func required(_ name: String, in place: String, _ schema: String = #"{"type": "string"}"#) -> String {
        #"{"name": "\#(name)", "in": "\#(place)", "required": true, "schema": \#(schema)}"#
    }

    static func files() throws -> OpenAPI.Map<String> {
        let form = #"{"type": "object", "properties": {"note": {"type": "string"}}}"#
        let reply = { (member: String) in
            #"{"description": "", "content": {"application/json": {"schema": {"type": "object", "properties": {"\#(member)": {"type": "string"}}}}}}"#
        }
        let parameters = [required("request", in: "path"), required("day", in: "path", #"{"type": "string", "format": "date"}"#), required("X-Key", in: "header")]
        let post = #"""
            {"parameters": [\#(parameters.joined(separator: ", "))], "requestBody": {"content": {"application/x-www-form-urlencoded": {"schema": \#(form)}}},
             "responses": {"200": \#(reply("a")), "201": \#(reply("b"))}}
            """#
        let output = try Shop.output(paths: #"{"/notes/{request}/{day}": {"post": \#(post)}}"#, profile: .init(namespace: "Shop", arguments: true))
        return try #require(output.modules().last { $0.name == "Shop Arguments" }).files
    }

    @Test
    func `the arguments of a call are members of one object, each by a key of its own`() throws {
        let text = try Self.files().map(\.element).joined()

        #expect(
            text.contains(
                """
                                JSON.Member("request", String.coder),
                                JSON.Member("day", Coder::Coder.Text<IETF.RFC.`3339`.FullDate>.coder),
                                JSON.Member("headers", HTTP.Header.Arguments(Shop.API.Notes.Request.UpdateHeaders.self)),
                                JSON.Member("request_value", Form.JSON(Shop.API.Notes.Request.Update.fields), absent: .init())
                            ),
                            forward: { values throws(JSON.Error) in Self(parameters: (((((), values.0), values.1), values.2), values.3)) },
                            backward: { (value: borrowing Self) throws(JSON.Error) in (value.parameters.0.0.0.1, value.parameters.0.0.1, value.parameters.0.1, value.parameters.1) }

                """
            ),
            "\(text)"
        )
    }

    @Test
    func `the arguments import what their coders come from, and export what their types show`() throws {
        let text = try Self.files().map(\.element).joined()

        for line in ["import Coder", "import Form", "import Form_JSON", "public import HTTP", "public import HTTP_Router_Arguments", "import IETF_RFC_3339", "import JSON_IETF_RFC_3339"] {
            #expect(text.split(separator: "\n").contains { $0 == line }, "\(line)")
        }
    }

    @Test
    func `a tag lists the calls it offers where it leaves one out`() throws {
        let scan = #""requestBody": {"content": {"multipart/form-data": {"schema": {"type": "object", "required": ["scan"], "properties": {"scan": {"type": "string", "format": "binary"}}}}}}, "#
        let output = try Shop.output(
            paths: #"{"/scans": {"get": \#(Shop.operation()), "delete": \#(Shop.operation()), "post": \#(Shop.operation(reply: nil, scan))}}"#,
            profile: .init(namespace: "Shop", arguments: true)
        )
        let cons = "Interface::Interface.Cons<Shop.API.Scans."

        #expect(output.contracts["API.Scans"]?.contains("Offer<\(cons)Get, \(cons)Delete, Interface::Interface.Empty<Shop.API.Scans>>>, ") == true)
    }
}

extension `OpenAPI.Generator.Offer Tests` {

    @Test
    func `a number of a call's address imports no module, for Swift has its type`() throws {
        let get = #"{"parameters": [\#(Self.required("id", in: "path", #"{"type": "integer", "format": "int64"}"#))], "responses": {}}"#
        let output = try Shop.output(paths: #"{"/notes/{id}": {"get": \#(get)}}"#, profile: .init(namespace: "Shop", arguments: true))
        let text = try #require(output.modules().last { $0.name == "Shop Arguments" }).files.map(\.element).joined()

        #expect(text.contains(#"JSON.Member("id", Int64.coder)"#))
        #expect(text.split(separator: "\n").filter { $0.contains("import ") && !$0.hasPrefix("@") } == ["import Coder", "public import JSON", "public import Shop"])
    }
}
