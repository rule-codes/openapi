import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Sharing Tests` {}

extension `OpenAPI.Generator.Sharing Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    static let order = ##"""
        {"type": "object", "properties": {"id": {"type": "string"}, "buyer": {"type": "object", "properties": {"name": {"type": "string"}}}}}
        """##

    static let paths = #"""
        {"/first": {"get": {"operationId": "first", "responses": {"200": {"description": "", "content": {"application/json": {"schema": \#(order)}}}}}},
         "/second": {"get": {"operationId": "second", "responses": {"200": {"description": "", "content": {"application/json": {"schema": \#(order)}}}}}}}
        """#

    static var profile: OpenAPI.Generator.Profile {
        var profile = OpenAPI.Generator.Profile(namespace: "Shop")
        profile.shared = true
        return profile
    }
}

extension `OpenAPI.Generator.Sharing Tests` {

    @Test
    func `a shape two replies repeat is one type, and what stands within it once stays nested`() throws {
        let output = try Shop.output(paths: Self.paths, profile: Self.profile)
        let text = Shop.all(output).joined()

        #expect(text.ranges(of: "struct FirstReply:").count == 1)
        #expect(text.ranges(of: "struct Buyer:").count == 1)
        #expect(output.record.types.map(\.element) == ["FirstReply"])
    }

    @Test
    func `without the setting each place has types of its own`() throws {
        let output = try Shop.output(paths: Self.paths)

        #expect(Shop.all(output).joined().ranges(of: "struct Buyer:").count == 2)
        #expect(output.record.types.isEmpty)
    }

    @Test
    func `a recorded shape keeps its name when an earlier place with it appears`() throws {
        let earlier = try Shop.output(paths: Self.paths, profile: Self.profile)
        let added = #"""
            {"/added": {"get": {"operationId": "added", "responses": {"200": {"description": "", "content": {"application/json": {"schema": \#(Self.order)}}}}}},
            """#
        let paths = added + Self.paths.dropFirst()
        let output = try Shop.output(paths: paths, profile: Self.profile, record: earlier.record)

        #expect(output.record.types.map(\.element) == ["FirstReply"])
    }

    @Test
    func `a recorded type whose name opens with its bracket names no shape`() throws {
        var record = OpenAPI.Generator.Record()
        record.types["(text)"] = "Text"
        let output = try Shop.output(paths: Self.paths, profile: Self.profile, record: record)

        #expect(output.record.types.map(\.element) == ["FirstReply"])
    }
}

extension `OpenAPI.Generator.Sharing Tests` {

    static func buyers(_ calls: String..., schemas: String = "{}", profile: OpenAPI.Generator.Profile = profile) throws -> Int {
        let paths = calls.enumerated().map { #""/\#($0.offset)a": {"post": \#($0.element)}"# }.joined(separator: ", ")
        return Shop.all(try Shop.output(paths: "{\(paths)}", schemas: schemas, profile: profile)).joined().ranges(of: "struct Buyer:").count
    }

    static func reply(_ schema: String, status: String = "200") -> String {
        #"{"responses": {"\#(status)": {"description": "", "content": {"application/json": {"schema": \#(schema)}}}}}"#
    }

    static func object(_ members: String) -> String { #"{"type": "object", "properties": {\#(members)}}"# }

    static let first = reply(order)

    @Test(arguments: [
        reply(object(#""a": \#(order)"#)), reply(object(#""a": {"type": "array", "items": \#(order)}"#)),
        reply(object(#""a": {"type": "object", "additionalProperties": \#(order)}"#)), reply(#"{"allOf": [\#(object(#""a": \#(order)"#))]}"#),
        reply(object(#""a": {"anyOf": [\#(order), {"type": "null"}]}"#)), reply(object(#""a": {"oneOf": [\#(order), {"type": "null"}]}"#)),
        #"{"requestBody": {"content": {"application/json": {"schema": \#(object(#""a": \#(order)"#))}}}, "responses": {}}"#,
    ])
    func `a repeated shape is found wherever it stands`(call: String) throws {
        #expect(try Self.buyers(Self.first, call) == 1)
        #expect(try Self.buyers(Self.first, call, profile: .init(namespace: "Shop")) == 2)
    }

    @Test
    func `the shape of a default reply counts as a place too`() throws {
        let paths = { (call: String) in #"{"/a": {"get": \#(call)}, "/b": {"get": \#(Self.reply(Self.order, status: "default"))}}"# }

        #expect(try Shop.output(paths: paths(Self.first), profile: Self.profile).record.types.names.count == 1)
        #expect(try Shop.output(paths: paths(Shop.operation()), profile: Self.profile).record.types.names.isEmpty)
    }

    @Test(arguments: [
        (
            #""a": \#(order)"#,
            #""a": {"description": "Told.", "type": "object", "properties": {"buyer": {"type": "object", "properties": {"name": {"type": "string", "example": "Ann"}}}, "id": {"type": "string"}}}"#
        ),
        (#""a": {"type": "array", "items": \#(order)}"#, #""a": {"items": \#(order), "type": "array", "description": "All."}"#),
        (#""a": {"type": "object", "additionalProperties": \#(order)}"#, #""a": {"additionalProperties": \#(order), "type": "object"}"#),
        (#""a": {"allOf": [\#(order)]}"#, #""a": {"description": "One.", "allOf": [\#(order)]}"#),
        (#""a": {"anyOf": [\#(order), {"type": "string"}]}"#, #""a": {"description": "One.", "anyOf": [\#(order), {"type": "string"}]}"#),
        (#""a": {"oneOf": [\#(order), {"type": "string"}]}"#, #""a": {"description": "One.", "oneOf": [\#(order), {"type": "string"}]}"#),
    ])
    func `a shape is the same whatever is said of it and in whatever order`(one: String, other: String) throws {
        let output = try Shop.output(
            paths: #"{"/a": {"get": \#(Self.reply(Self.object(#"\#(one), "b": true"#)))}, "/b": {"get": \#(Self.reply(Self.object(#""b": true, \#(other)"#)))}}"#,
            profile: Self.profile
        )

        #expect(Shop.all(output).joined().ranges(of: "struct Buyer:").count == 1)
    }

    @Test
    func `the order in which a shape states its required names tells nothing apart`() throws {
        let shape = { (names: String) in #"{"type": "object", "required": [\#(names)], "properties": {"a": {"type": "string"}, "b": {"type": "string"}}}"# }
        let output = try Shop.output(
            paths: #"{"/a": {"get": \#(Self.reply(shape(#""a", "b""#)))}, "/b": {"get": \#(Self.reply(shape(#""b", "a""#)))}}"#,
            profile: Self.profile
        )

        #expect(output.record.types.names.count == 1)
    }

    @Test
    func `a union of objects that two replies repeat is one type`() throws {
        let union = Self.reply(#"{"oneOf": [\#(Self.order), \#(Self.object(#""note": {"type": "string"}"#))]}"#)
        let output = try Shop.output(paths: #"{"/a": {"get": \#(union)}, "/b": {"get": \#(union)}}"#, profile: Self.profile)

        #expect(output.record.types.names.count == 1)
        #expect(Shop.all(output).joined().ranges(of: "struct Buyer:").count == 1)
    }

    @Test
    func `a shape of a component that repeats is one type beside the component`() throws {
        let schemas = #"{"Sale": \#(Self.object(#""order": \#(Self.order)"#)), "Return": \#(Self.object(#""order": \#(Self.order)"#))}"#
        let used = Self.reply(##"{"anyOf": [{"$ref": "#/components/schemas/Sale"}, {"$ref": "#/components/schemas/Return"}]}"##)

        #expect(try Self.buyers(used, schemas: schemas) == 1)
        #expect(try Self.buyers(used, schemas: schemas, profile: .init(namespace: "Shop")) == 2)
    }

    @Test
    func `a description without paths, components or schemas is left as it is`() throws {
        let bare = try OpenAPI.Document(["openapi": "3.1.0", "info": ["title": "Shop", "version": "1"], "components": [:]])
        #expect(try OpenAPI.Generator(bare, profile: Self.profile).output().record.types.isEmpty)

        let read = `OpenAPI.Generator.Profile Tests`.self
        let paths =
            #"{"/a": {"get": \#(Self.first), "put": {"responses": {"200": {"description": "", "content": {"application/json": {}}}, "204": {"description": ""}}}}, "/b": {"get": \#(Self.first)}}"#
        let own = try OpenAPI.Document(try read.value(#"{"openapi": "3.1.0", "info": {"title": "Shop", "version": "1"}, "paths": \#(paths)}"#))
        #expect(try OpenAPI.Generator(own, profile: Self.profile).output().record.types.map(\.element) == ["GetAReply"])
    }
}

extension `OpenAPI.Generator.Sharing Tests` {

    @Test
    func `a schema that takes anything is a choice of its own beside a shape`() throws {
        let choice = Self.reply(Self.object(#""a": {"anyOf": [true, \#(Self.order)]}"#))

        #expect(try Self.buyers(choice, choice) == 1)
    }
}

extension `OpenAPI.Generator.Sharing Tests` {

    static func names(_ calls: String..., record: OpenAPI.Generator.Record = .init()) throws -> [String] {
        let paths = calls.enumerated().map { #""/\#($0.offset)": {"get": \#($0.element)}"# }.joined(separator: ", ")
        return try Shop.output(paths: "{\(paths)}", profile: profile, record: record).record.types.names
    }

    @Test
    func `a member of a choice is not shared itself, though what stands within it is`() throws {
        let any = { (members: String) in Self.reply(Self.object(#""a": {"anyOf": [\#(members)]}"#)) }
        let place = "shared get /0 200 application/json"

        #expect(try Self.names(Self.first, any(#"\#(Self.order), {"type": "null"}"#)) == [place])
        #expect(try Self.names(Self.first, any(#"\#(Self.order), {"type": "string"}"#)) == [place + ".buyer"])
        #expect(try Self.names(Self.first, any("true, \(Self.order)")) == [place + ".buyer"])
    }

    @Test
    func `a value that may be anything is no shape`() throws {
        #expect(try Self.names(Self.reply(Self.object(#""a": true"#)), Self.reply(Self.object(#""a": true, "b": {"type": "string"}"#))).isEmpty)

        let any = #""a": {"anyOf": [true, {"type": "array", "items": {"type": "string"}}, {"type": "string"}]}"#
        #expect(try Self.names(Self.reply(Self.object(any)), Self.reply(Self.object(any + #", "b": {"type": "string"}"#))).isEmpty)
    }

    @Test
    func `a recorded type of another coding keeps the place of its shape`() throws {
        var record = OpenAPI.Generator.Record()
        record.types["shared get /1 200 application/json (xml)"] = "Text"

        #expect(try Self.names(Self.first, Self.first, record: record) == ["shared get /1 200 application/json"])
        #expect(try Self.names(Self.first, Self.first) == ["shared get /0 200 application/json"])
    }
}
