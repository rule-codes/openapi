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
    func `the arguments of a call without parameters take the coder their module has`() throws {
        let output = try Shop.output(paths: #"{"/notes": {"delete": {"responses": {}}}}"#, profile: .init(namespace: "Shop", arguments: true))
        let text = try #require(output.modules().last { $0.name == "Shop Arguments" }).files.map(\.element).joined()

        #expect(text.contains("\nextension Shop.API.Notes.Delete.Input: JSON.Coded {}\n"), "\(text)")
        #expect(!text.contains("JSON.Object("), "\(text)")
        #expect(
            text.split(separator: "\n").filter { $0.contains("import ") && !$0.hasPrefix("@") }
                == ["import HTTP_Router_Arguments", "public import JSON", "public import Shop"],
            "\(text)"
        )
    }

    @Test
    func `a number of a call's address imports no module, for Swift has its type`() throws {
        let get = #"{"parameters": [\#(Self.required("id", in: "path", #"{"type": "integer", "format": "int64"}"#))], "responses": {}}"#
        let output = try Shop.output(paths: #"{"/notes/{id}": {"get": \#(get)}}"#, profile: .init(namespace: "Shop", arguments: true))
        let text = try #require(output.modules().last { $0.name == "Shop Arguments" }).files.map(\.element).joined()

        #expect(text.contains(#"JSON.Member("id", Int64.coder)"#))
        #expect(text.split(separator: "\n").filter { $0.contains("import ") && !$0.hasPrefix("@") } == ["import Coder", "public import JSON", "public import Shop"])
    }

    @Test
    func `a number an address writes as text is offered as text, and imports only the coder`() throws {
        let get = #"{"parameters": [\#(Self.required("id", in: "path", #"{"type": "string", "format": "int64"}"#))], "responses": {}}"#
        let output = try Shop.output(paths: #"{"/notes/{id}": {"get": \#(get)}}"#, profile: .init(namespace: "Shop", arguments: true))
        let text = try #require(output.modules().last { $0.name == "Shop Arguments" }).files.map(\.element).joined()

        #expect(text.contains(#"JSON.Member("id", Coder::Coder.Text<Int64>.coder)"#))
        #expect(text.split(separator: "\n").filter { $0.contains("import ") && !$0.hasPrefix("@") } == ["import Coder", "public import JSON", "public import Shop"])
    }
}

extension `OpenAPI.Generator.Offer Tests` {

    static let scan =
        #"{"requestBody": {"content": {"multipart/form-data": {"schema": {"type": "object", "required": ["scan"], "properties": {"scan": {"type": "string", "format": "binary"}}}}}}, "responses": {}}"#

    @Test
    func `an area lists what it offers only where a call or an area beneath it is left out`() throws {
        let get = Shop.operation()
        let output = try Shop.output(
            paths: #"{"/a": {"get": \#(get)}, "/a/notes": {"get": \#(get)}, "/a/scans": {"post": \#(Self.scan)}, "/b": {"get": \#(get)}, "/b/c": {"get": \#(get)}}"#,
            profile: .init(namespace: "Shop", arguments: true)
        )
        let offered = output.contracts.filter { $0.element.contains("typealias Offered = ") }

        #expect(offered.map(\.name) == ["API.A.Scans", "API.A"])
        #expect(offered.last?.element.contains("Interface::Interface.Cons<Shop.API.A.Structure.notes, Interface::Interface.Empty<Shop.API.A>>>") == true)
    }

    @Test
    func `a reply of several cases is offered by the names of its cases, with a value or without`() throws {
        let content = #""content": {"application/json": {"schema": {"type": "object", "properties": {"a": {"type": "string"}}}}}"#
        let headers = #""headers": {"x-b": {"schema": {"type": "string"}}}"#
        let other = content.replacing(#""a""#, with: #""b""#)
        let output = try Shop.output(
            paths:
                #"{"/a": {"get": {"responses": {"200": {"description": "", \#(content)}, "201": {"description": "", \#(other)}, "204": {"description": ""}}}}, "/b": {"get": {"responses": {"200": {"description": "", \#(headers), \#(content)}}}}}"#,
            profile: .init(namespace: "Shop", arguments: true)
        )
        let text = output.arguments.map(\.element).joined()

        #expect(text.contains("                case \"noContent\": .noContent\n"))
        #expect(text.contains("                case .noContent: (\"noContent\", .null)\n"))
        #expect(text.contains("                case .ok(let value): (\"ok\", try "))
        #expect(text.contains("extension Shop.API.B.Reply.GetHeaders: JSON.Coded {\n    public static var coder: HTTP.Header.Arguments<Self> { .init() }\n}\n"))
    }

    @Test
    func `arguments that only take parts of HTTP import it for themselves`() throws {
        let output = try Shop.output(
            paths:
                #"{"/letters": {"post": {"requestBody": {"content": {"multipart/form-data": {"schema": {"type": "object", "properties": {"to": {"type": "string"}, "scan": {"type": "string", "format": "binary"}}}}}}, "responses": {}}}}"#,
            profile: .init(namespace: "Shop", arguments: true)
        )
        let lines = try #require(output.modules().last { $0.name == "Shop Arguments" }).files.map(\.element).joined().split(separator: "\n")

        #expect(lines.contains("import HTTP") && lines.contains("import HTTP_Router_Arguments"))
        #expect(!lines.contains("public import HTTP"))
    }
}
