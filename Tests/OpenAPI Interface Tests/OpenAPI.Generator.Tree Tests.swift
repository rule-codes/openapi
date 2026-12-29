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

extension `OpenAPI.Generator.Tree Tests` {

    static func place(_ name: String) -> String { #"{"name": "\#(name)", "in": "path", "required": true, "schema": {"type": "string"}}"# }

    static func get(_ names: String...) -> String { #"{"get": {"parameters": [\#(names.map(place).joined(separator: ", "))], "responses": {}}}"# }

    static func excepted(_ paths: String, reserved: [String] = []) throws -> [String: String] {
        let output = try Shop.output(paths: paths, profile: .init(namespace: "Shop", reserved: reserved))
        let lines = output.contracts.map { (name: $0, lines: $1.split(separator: "\n").filter { $0.contains("HTTP.Segments.Except(") }) }
        return lines.reduce(into: [:]) { found, file in if !file.lines.isEmpty { found[file.name] = file.lines.map { $0.drop { $0 == " " } }.joined(separator: " ") } }
    }

    @Test
    func `a parameter that may hold slashes leaves the longer paths of fixed words to their own calls`() throws {
        let paths = #"{"/files/{path}": \#(Self.get("path")), "/files/a/b": \#(Self.get()), "/files/{path}/c/d": \#(Self.get("path")), "/notes/a/b": \#(Self.get())}"#

        #expect(try Self.excepted(paths, reserved: ["path"]) == ["API.Files": #"HTTP.Segments.Except("files/a/b")"#])
    }

    @Test
    func `a path with an ending yields only what has that ending, and the first difference decides who yields`() throws {
        let paths = #"""
            {"/a/{id}.json": \#(Self.get("id")), "/a/x": \#(Self.get()), "/a/y.json": \#(Self.get()), "/b/{id}/all": \#(Self.get("id")), "/b/one/{id}": \#(Self.get("id")),
             "/c/{id}.json/{of}": \#(Self.get("id", "of")), "/c/{id}.xml/all": \#(Self.get("id"))}
            """#
        let output = try Shop.output(paths: paths, profile: .init(namespace: "Shop", spelling: .init(ending: ".json")))
        let text = output.contracts.map(\.element).joined()

        #expect(text.contains(#"HTTP.Segments.Except("a/y.json")"#))
        #expect(text.contains(#"HTTP.Segments.Except("b/one/{}")"#))
        #expect(text.ranges(of: "HTTP.Segments.Except(").count == 2)
    }

    @Test
    func `a path that is no path of the description's form is refused or passed over`() throws {
        #expect(throws: OpenAPI.Generator.Error.self) { try Shop.output(paths: ##"{"/a": {"$ref": "#/components/pathItems/a"}}"##) }
        #expect(throws: OpenAPI.Generator.Error.description(.unexpected("b", at: JSON_Schema.Location(["paths", "/a", "x-place"])))) {
            try Shop.output(paths: #"{"/a": {"x-place": "b", "get": \#(Shop.operation())}}"#)
        }
        #expect(try Shop.output(paths: #"{"a": {"get": \#(Shop.operation())}, "/b": {"get": \#(Shop.operation())}}"#).record.operations.names == ["GET /b"])
    }
}

extension `OpenAPI.Generator.Tree Tests` {

    @Test
    func `a path yields nothing to one whose word or action differs from its own`() throws {
        let paths = #"""
            {"/a/{id}.json": \#(Self.get("id")), "/{of}/x": \#(Self.get("of")), "/b/{id}:pay": \#(Self.get("id")), "/{of}/{id}:void": \#(Self.get("of", "id"))}
            """#
        let output = try Shop.output(paths: paths, profile: .init(namespace: "Shop", spelling: .init(ending: ".json", verb: ":")))

        #expect(output.record.operations.names.count == 4)
        #expect(!output.contracts.map(\.element).joined().contains("HTTP.Segments.Except("))
    }

    @Test
    func `a call that no other hides keeps its place beside those that are ordered`() throws {
        let call = Shop.operation()
        let output = try Shop.output(paths: #"{"/a": {"get": \#(call)}, "/b?x=1": {"get": \#(call)}, "/b?x=1&y=2": {"get": \#(call)}}"#)

        #expect(output.described.count == 3)
        #expect(output.record.operations.names == ["GET /b?x=1&y=2", "GET /b?x=1", "GET /a"])
    }
}

extension `OpenAPI.Generator.Tree Tests` {

    @Test
    func `a path of the same length yields the words, and keeps the parameters of the other in them`() throws {
        let paths = #"{"/a/{id}/{of}": \#(Self.get("id", "of")), "/a/one/{of}": \#(Self.get("of")), "/x/a/b": \#(Self.get())}"#

        #expect(try Self.excepted(paths) == ["API.A": #"HTTP.Segments.Except("a/one/{}")"#])
        #expect(try Self.excepted(#"{"/a/{id}": \#(Self.get("id")), "/x/a/b": \#(Self.get())}"#).isEmpty)
    }

    @Test
    func `a parameter the description lets hold slashes yields longer paths too`() throws {
        let long = Self.get("path").replacing(#""in": "path""#, with: #""in": "path", "allowReserved": true"#)

        #expect(try Self.excepted(#"{"/files/{path}": \#(long), "/files/a/b": \#(Self.get())}"#) == ["API.Files": #"HTTP.Segments.Except("files/a/b")"#])
        #expect(try Self.excepted(#"{"/files/{path}": \#(Self.get("path")), "/files/a/b": \#(Self.get())}"#).isEmpty)
    }
}
