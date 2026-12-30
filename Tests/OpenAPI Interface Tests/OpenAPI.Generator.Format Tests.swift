import Byte
import IETF_RFC_8259
import OpenAPI
import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Format Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    static let formats: [(name: String, value: String, module: String)] = [
        ("date-time", "IETF.RFC.`3339`.DateTime", "IETF_RFC_3339"),
        ("dateTime", "IETF.RFC.`3339`.DateTime", "IETF_RFC_3339"),
        ("date", "IETF.RFC.`3339`.FullDate", "IETF_RFC_3339"),
        ("time", "IETF.RFC.`3339`.FullTime", "IETF_RFC_3339"),
        ("uuid", "IETF.RFC.`9562`.UUID", "IETF_RFC_9562"),
        ("uri", "IETF.RFC.`3986`.URI", "IETF_RFC_3986"),
        ("uri-template", "IETF.RFC.`6570`.Template", "IETF_RFC_6570"),
        ("email", "Email::Email.Address", "Email"),
        ("hostname", "Domain::Domain", "Domain"),
        ("ipv4", "IETF.RFC.`791`.IPv4.Address", "IETF_RFC_791"),
        ("ipv6", "IETF.RFC.`4291`.IPv6.Address", "IETF_RFC_4291"),
        ("decimal", "Decimal::Decimal.Format128", "Decimal"),
        ("int64", "Int64", "Coder"),
        ("uint64", "UInt64", "Coder"),
        ("currency", "ISO.`4217`.Code", "ISO_4217"),
        ("google-duration", "Google.ProtocolBuffers.Duration", "Google_Protocol_Buffers"),
        ("google-fieldmask", "Google.ProtocolBuffers.FieldMask", "Google_Protocol_Buffers"),
    ]

    private static func text(
        _ schema: String,
        profile: OpenAPI.Generator.Profile = .init(namespace: "Shop")
    ) throws -> String {
        let item = ##"{"$ref": "#/components/schemas/Item"}"##
        let output = try Shop.output(
            paths: #"""
                {"/items/{key}": {"post": {
                    "parameters": [{"name": "key", "in": "path", "required": true, "schema": \#(schema)},
                                   {"name": "after", "in": "query", "schema": \#(schema)}],
                    "requestBody": {"content": {"application/json": {"schema": \#(item)}}},
                    "responses": {"200": {"description": "", "content": {"application/json": {"schema": \#(item)}}}}}}}
                """#,
            schemas: #"""
                {"Item": {"type": "object", "required": ["one"], "properties": {
                    "one": \#(schema), "many": {"type": "array", "items": \#(schema)}, "note": {"type": "string"}}}}
                """#,
            profile: profile
        )
        return (output.types.map(\.element) + output.contracts.map(\.element)).joined()
    }

    @Test
    func `a number of the format decimal keeps its digits, as a number in JSON and as a text elsewhere`() throws {
        let text = try Self.text(#"{"type": "number", "format": "decimal"}"#)
        #expect(text.contains("public var one: JSON.Decimal\n"))
        #expect(text.contains("public var many: [JSON.Decimal]?\n"))
        #expect(text.contains("public var after: Coder::Coder.Text<Decimal::Decimal.Format128>?\n"))
        #expect(text.contains("(key: Coder::Coder.Text<Decimal::Decimal.Format128>, _ query:"))
        #expect(text.contains("public import JSON_Decimal\n"))
        #expect(!text.contains("Double"))
    }

    @Test(arguments: ["float", "double"])
    func `a number of another format is a Double`(format: String) throws {
        let text = try Self.text(#"{"type": "number", "format": "\#(format)"}"#)
        #expect(text.contains("public var one: Double\n"))
        #expect(!text.contains("JSON_Decimal"))
    }

    @Test(arguments: formats)
    func `a text of a stated format is its value, wherever it stands`(name: String, value: String, module: String) throws {
        let text = try Self.text(#"{"type": "string", "format": "\#(name)"}"#)
        let type = "Coder::Coder.Text<\(value)>"
        #expect(text.contains("public var one: \(type)\n"))
        #expect(text.contains("public var many: [\(type)]?\n"))
        #expect(text.contains("public var after: \(type)?\n"))
        #expect(text.contains("(key: \(type), _ query:"))
        #expect(text.contains("HTTP.Segment.form(\(type).self)"))
        #expect(text.contains("public import \(module)\n"))
        #expect(text.contains("public var note: String?\n"))
    }

    @Test(arguments: [#"{"type": "string", "format": "repo.nwo"}"#, #"{"type": "string", "contentEncoding": "gzip", "format": "uri"}"#])
    func `a text of a format without a type stays text`(schema: String) throws {
        #expect(try Self.text(schema).contains("public var one: String\n"))
    }

    @Test
    func `an integer of format int64 stays an integer, in a path too`() throws {
        let text = try Self.text(#"{"type": "integer", "format": "int64"}"#)
        #expect(text.contains("public var one: Int64\n"))
        #expect(text.contains("(key: Int64, _ query:"))
        #expect(!text.contains("Coder.Text"))
    }

    @Test(arguments: [("uint64", "UInt64"), ("uint", "UInt"), ("uint32", "UInt32"), ("int32", "Int32"), ("int128", "Int64")])
    func `an integer is of the type its format states, in a path and a query too`(format: String, type: String) throws {
        let text = try Self.text(#"{"type": "integer", "format": "\#(format)"}"#)
        #expect(text.contains("public var one: \(type)\n"))
        #expect(text.contains("public var many: [\(type)]?\n"))
        #expect(text.contains("public var after: \(type)?\n"))
        #expect(text.contains("(key: \(type), _ query:"))
    }

    @Test
    func `a path part two calls state in two widths is one integer that holds both`() throws {
        let call = { (method: String, format: String) in
            ##""\##(method)": {"parameters": [{"name": "id", "in": "path", "required": true, "schema": {"type": "integer"\##(format)}}], "responses": {}}"##
        }
        let output = try Shop.output(paths: #"{"/items/{id}": {\#(call("get", #", "format": "uint64""#)), \#(call("delete", ""))}}"#)
        let text = output.contracts.map(\.element).joined()

        #expect(text.contains("(id: UInt64"))
        #expect(!text.contains("id: String"))
    }

    @Test
    func `an integer without a format stays as it was`() throws {
        #expect(try Self.text(#"{"type": "integer"}"#).contains("public var one: Int64\n"))
    }

    @Test
    func `a format does not take the place of the values a text may have`() throws {
        let text = try Self.text(#"{"type": "string", "format": "uri", "enum": ["https://a.example", "https://b.example"]}"#)
        #expect(text.contains("public var one: Shop.Item.One\n"))
    }

    @Test
    func `the profile states a format the description tells only in prose`() throws {
        let profile = OpenAPI.Generator.Profile(namespace: "Shop", formats: ["Item": ["note": "date-time"]])
        let text = try Self.text(#"{"type": "string"}"#, profile: profile)
        #expect(text.contains("public var note: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>?\n"))
    }

    @Test
    func `the profile takes back a format that is wrong`() throws {
        let profile = OpenAPI.Generator.Profile(namespace: "Shop", formats: ["Item": ["one": "text"]])
        let text = try Self.text(#"{"type": "string", "format": "uri"}"#, profile: profile)
        #expect(text.contains("public var one: String\n"))
        #expect(text.contains("public var many: [Coder::Coder.Text<IETF.RFC.`3986`.URI>]?\n"))
    }

    @Test
    func `a parameter that is part of its segment stays text`() throws {
        let output = try Shop.output(
            paths: #"""
                {"/items/{day}.json": {"get": {
                    "parameters": [{"name": "day", "in": "path", "required": true, "schema": {"type": "string", "format": "date"}}],
                    "responses": {"200": {"description": ""}}}}}
                """#,
            profile: .init(namespace: "Shop", spelling: .init(ending: ".json"))
        )
        #expect(output.contracts.map(\.element).joined().contains("HTTP.Segment.Value<String>(ending: \".json\")"))
    }

    private static let identifier = OpenAPI.Generator.Profile.FormatType(
        type: "W3C.DID",
        module: "W3C_DID",
        json: "W3C_DID_JSON",
        form: "W3C_DID_Form"
    )

    @Test
    func `a format a profile gives a type is that type, with its modules imported`() throws {
        let profile = OpenAPI.Generator.Profile(namespace: "Shop", formatTypes: ["did": Self.identifier])
        let text = try Self.text(#"{"type": "string", "format": "did"}"#, profile: profile)
        let type = "Coder::Coder.Text<W3C.DID>"
        #expect(text.contains("public var one: \(type)\n"))
        #expect(text.contains("public var many: [\(type)]?\n"))
        #expect(text.contains("public var after: \(type)?\n"))
        #expect(text.contains("HTTP.Segment.form(\(type).self)"))
        #expect(text.contains("public import W3C_DID\n"))
        #expect(text.contains("import W3C_DID_JSON\n"))
        #expect(text.contains("import W3C_DID_Form\n"))
    }

    @Test
    func `a format whose type codes itself is that type, not the text of it`() throws {
        var itself = Self.identifier
        itself.isItself = true
        let profile = OpenAPI.Generator.Profile(namespace: "Shop", formatTypes: ["did": itself])
        let text = try Self.text(#"{"type": "string", "format": "did"}"#, profile: profile)
        #expect(text.contains("public var one: W3C.DID\n"))
        #expect(text.contains("public var many: [W3C.DID]?\n"))
        #expect(!text.contains("Coder::Coder.Text<W3C.DID>"))
        #expect(text.contains("public import W3C_DID\n"))
        #expect(text.contains("import W3C_DID_JSON\n"))
    }

    @Test
    func `a module does not import itself for a type that it declares`() throws {
        var own = Self.identifier
        own.module = "Shop_Types"
        own.json = "Shop_Types"
        own.isItself = true
        let profile = OpenAPI.Generator.Profile(namespace: "Shop", formatTypes: ["did": own])
        let output = try Shop.output(
            paths: #"""
                {"/items": {"get": {"responses": {"200": {"description": "", "content": {"application/json": {"schema": {"$ref": "#/components/schemas/Item"}}}}}}}}
                """#,
            schemas: #"{"Item": {"type": "object", "properties": {"one": {"type": "string", "format": "did"}}}}"#,
            profile: profile
        )
        let types = output.modules().filter { $0.name == "Shop Types" }.flatMap { $0.files.map(\.element) }
        #expect(types.contains { $0.contains("public var one: W3C.DID?") })
        #expect(!types.contains { $0.contains("import Shop_Types\n") })
    }

    @Test
    func `a profile reads that the type of a format codes itself`() throws {
        let text = #"{"namespace": "Shop", "formatTypes": {"did": {"type": "A", "module": "B", "json": "C", "form": "D", "itself": true}}}"#
        let value = try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) })
        #expect(try OpenAPI.Generator.Profile(value).formatTypes["did"]?.isItself == true)
    }

    @Test
    func `a profile reads the type of a format from its JSON`() throws {
        let text = #"{"namespace": "Shop", "formatTypes": {"did": {"type": "W3C.DID", "module": "W3C_DID", "json": "W3C_DID_JSON", "form": "W3C_DID_Form"}}}"#
        let value = try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) })
        #expect(try OpenAPI.Generator.Profile(value).formatTypes["did"] == Self.identifier)
    }

    @Test(arguments: [#"{"type": "W3C.DID"}"#, #"{"type": "A", "module": "B", "json": "C", "form": "D", "other": "E"}"#])
    func `a type of a format states its type and its three modules and nothing else`(stated: String) throws {
        let text = #"{"namespace": "Shop", "formatTypes": {"did": \#(stated)}}"#
        let value = try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) })
        #expect(throws: OpenAPI.Error.self) { try OpenAPI.Generator.Profile(value) }
    }
}

extension `OpenAPI.Generator.Format Tests` {

    private static func exports(_ parameters: String, reply: String = #"{"type": "string"}"#) throws -> [String] {
        let output = try Shop.output(
            paths: #"""
                {"/items": {"get": {
                    "parameters": [\#(parameters)],
                    "responses": {"200": {"description": "", "content": {"application/json": {"schema": \#(reply)}}}}}}}
                """#
        )
        return output.modules().flatMap { module in
            (module.files["Exports"] ?? "").split(separator: "\n").compactMap { $0.split(separator: " ").last.map(String.init) }
        }
    }

    @Test
    func `the modules of a value a call takes are exported, with the coding that reads it from text`() throws {
        let query = #"{"name": "after", "in": "query", "schema": {"type": "string", "format": "uuid"}}"#
        let exports = try Self.exports(query)
        #expect(exports.contains("Coder") && exports.contains("IETF_RFC_9562"))
        #expect(exports.contains("JSON_IETF_RFC_9562") || exports.contains("Form_IETF_RFC_4122"))
    }

    @Test
    func `the module of a URI template is not exported, for it brings a Dictionary that hides Swift's own`() throws {
        let template = #"{"type": "object", "properties": {"items": {"type": "string", "format": "uri-template"}}}"#
        let exports = try Self.exports("", reply: template)
        #expect(exports.contains("Coder"))
        #expect(!exports.contains("IETF_RFC_6570"))
    }

    @Test
    func `the module of an open value in a reply is exported`() throws {
        #expect(try Self.exports("", reply: #"{"type": "object", "properties": {"extra": {}}}"#) == ["JSON", "Shop_Types"])
    }

    @Test
    func `a call of plain text exports no module of another package`() throws {
        let query = #"{"name": "after", "in": "query", "schema": {"type": "string"}}"#
        #expect(try Self.exports(query) == ["Shop_Types"])
    }
}

extension `OpenAPI.Generator.Format Tests` {

    @Test
    func `a stated format reaches a property of a part and each of its alternatives`() throws {
        let item = """
            {"allOf": [{"type": "object", "properties": {
              "some": {"anyOf": [{"type": "string"}, {"type": "null"}]},
              "other": {"oneOf": [{"type": "string"}, {"type": "null"}]}}}]}
            """
        let get = `OpenAPI Interface Tests`.operation(reply: ##"{"$ref": "#/components/schemas/Item"}"##)
        let profile = OpenAPI.Generator.Profile(namespace: "Shop", formats: ["Item": ["some": "date-time", "other": "date-time"]])
        let output = try `OpenAPI Interface Tests`.output(paths: #"{"/item": {"get": \#(get)}}"#, schemas: #"{"Item": \#(item)}"#, profile: profile)
        let text = output.types.map(\.element).joined()

        #expect(text.contains("public var some: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>?\n"))
        #expect(text.contains("public var other: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>?\n"))
    }

    @Test
    func `a profile reads the formats of the properties of a schema from its JSON`() throws {
        let value = try IETF.RFC.`8259`.Decode.parse(
            #"{"namespace": "Shop", "formats": {"Item": {"note": "date-time"}}}"#.utf8.map { Byte($0) }
        )

        #expect(try OpenAPI.Generator.Profile(value).formats == ["Item": ["note": "date-time"]])
    }
}

extension `OpenAPI.Generator.Format Tests` {

    @Test
    func `a stated format of a property that holds no text, or that is not there, is refused`() {
        for (property, reason) in [("count", OpenAPI.Generator.Refusal.Reason.unfit), ("open", .unfit), ("gone", .absent)] {
            let error = #expect(throws: OpenAPI.Generator.Error.self) {
                try Shop.output(
                    paths: ##"{"/a": {"get": \##(Shop.operation(reply: ##"{"$ref": "#/components/schemas/Order"}"##))}}"##,
                    schemas: #"{"Order": {"allOf": [true, {"type": "object", "properties": {"count": {"type": "integer"}, "open": true}}]}}"#,
                    profile: .init(namespace: "Shop", formats: ["Order": [property: "date"]])
                )
            }
            guard case .profile(let refusals)? = error else {
                Issue.record("\(property) was not refused")
                return
            }
            #expect(refusals.map(\.description) == ["formats Order.\(property): \(reason.rawValue)"])
        }
    }

    @Test
    func `a stated format reaches a text that may be null`() throws {
        let output = try Shop.output(
            paths: ##"{"/a": {"get": \##(Shop.operation(reply: ##"{"$ref": "#/components/schemas/Order"}"##))}}"##,
            schemas: #"{"Order": {"type": "object", "properties": {"day": {"type": ["string", "null"]}}}}"#,
            profile: .init(namespace: "Shop", formats: ["Order": ["day": "date"]])
        )

        #expect(output.types["Types.Order"]?.contains("public var day: Coder::Coder.Text<IETF.RFC.`3339`.FullDate>?") == true)
    }
}
