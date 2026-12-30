import Testing

@testable import OpenAPI_Interface

@Suite struct `OpenAPI.Generator.Body Tests` {}

extension `OpenAPI.Generator.Body Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    static let named = #"{"type": "object", "properties": {"name": {"type": "string"}}}"#

    static let titled = #"{"type": "object", "properties": {"title": {"type": "string"}}}"#

    static func media(_ type: String, _ schema: String? = nil) -> String {
        #""\#(type)": {\#(schema.map { #""schema": \#($0)"# } ?? "")}"#
    }

    static func call(_ media: String..., method: String = "post", isRequired: Bool = false, rest: String = "") -> String {
        let body = #"{"required": \#(isRequired), "content": {\#(media.joined(separator: ", "))}}"#
        return #"{"\#(method)": {\#(rest)"requestBody": \#(body), "responses": {}}}"#
    }

    static func output(_ call: String) throws -> OpenAPI.Generator.Output { try Shop.output(paths: #"{"/items": \#(call)}"#) }

    static func text(_ output: OpenAPI.Generator.Output) -> String { Shop.all(output).joined() }
}

extension `OpenAPI.Generator.Body Tests` {

    @Test(arguments: [
        ("text/csv", "createCSV", #"HTTP.Body.Octets(type: "text", subtype: "csv")"#),
        ("application/sdp", "createSDP", #"HTTP.Body.Octets(type: "application", subtype: "sdp")"#),
        ("application/octet-stream", "createBytes", "HTTP.Body.Octets()"),
        ("text/plain", "createText", "HTTP.Body.Text()"),
        ("application/x-thing", "createThing", #"HTTP.Body.Octets(type: "application", subtype: "x-thing")"#),
        ("application/vnd.shop.order", "createShopOrder", #"HTTP.Body.Octets(type: "application", subtype: "vnd.shop.order")"#),
    ])
    func `a body in a second format is a call of its own, named by that format`(type: String, name: String, coder: String) throws {
        let output = try Self.output(Self.call(Self.media("application/json", Self.named), Self.media(type, Self.titled)))
        let text = Self.text(output)

        #expect(output.record.operations["POST /items"] == "items.create(_:)")
        #expect(output.record.operations["POST /items#Content-Type=\(type)"] == "items.\(name)(_:)")
        #expect(output.described == ["POST /items", "POST /items#Content-Type=\(type)"])
        #expect(text.contains(#".init(unchecked: "Content-Type"), .init(unchecked: "\#(type)")"#))
        #expect(text.contains("        HTTP.Body.Coded(\(coder))\n"))
        #expect(output.gaps.isEmpty)
    }

    @Test(arguments: ["application/xml", "text/xml"])
    func `a second format in XML without a name for its root is a gap`(type: String) throws {
        let output = try Self.output(Self.call(Self.media("application/json", Self.named), Self.media(type, Self.titled)))

        #expect(output.record.operations["POST /items#Content-Type=\(type)"] == "items.createXML()")
        #expect(output.gaps.map(\.description) == ["body without a model: POST /items#Content-Type=\(type) (\(type))"])
    }

    @Test
    func `a second format in lines of JSON is a call of its own, also for the same schema`() throws {
        let output = try Self.output(Self.call(Self.media("application/json", Self.named), Self.media("application/x-ndjson", Self.named)))

        #expect(output.record.operations["POST /items#Content-Type=application/x-ndjson"] == "items.createNDJSON(_:)")
    }

    @Test(arguments: ["*/*", "image/*"])
    func `a file whose type is a range takes the type from the caller`(type: String) throws {
        let output = try Self.output(Self.call(Self.media(type, #"{"type": "string", "format": "binary"}"#), isRequired: true))
        let text = Self.text(output)

        #expect(text.contains("func create(_ request: HTTP.Body.Media)"))
        #expect(text.contains("HTTP.Body.Media.Coder()"))
        #expect(!text.contains(type))
    }

    @Test(arguments: [
        ("*/*", titled),
        ("application/x-www-form-urlencoded", titled),
        ("multipart/form-data", titled),
        ("multipart/form-data", named),
        ("application/x-thing", named),
    ])
    func `a second format that says nothing new is no call of its own`(type: String, schema: String) throws {
        let output = try Self.output(Self.call(Self.media("application/json", Self.named), Self.media(type, schema)))

        #expect(output.record.operations.map(\.name) == ["POST /items"])
    }

    @Test
    func `a second body of the same format is no call of its own`() throws {
        let output = try Self.output(
            Self.call(Self.media("application/json", Self.named), Self.media("text/csv"), Self.media("text/csv; header=present", Self.titled))
        )

        #expect(output.record.operations.map(\.name) == ["POST /items", "POST /items#Content-Type=text/csv"])
        #expect(output.described == ["POST /items", "POST /items#Content-Type=text/csv"])
    }

    @Test
    func `a second format that takes files is a call of its own, told by a mark and no header`() throws {
        let file = #"{"type": "object", "properties": {"file": {"type": "string", "format": "binary"}}}"#
        let output = try Self.output(Self.call(Self.media("application/json", Self.named), Self.media("multipart/form-data", file)))
        let text = Self.text(output)

        #expect(output.record.operations["POST /items#Content-Type=multipart/form-data"] == "items.createMultipart(_:)")
        #expect(output.marked["POST /items#Content-Type=multipart/form-data"] == "Shop.API.Items.CreateMultipart")
        #expect(text.contains("HTTP.Body.multipart(Shop.API.Items.Request.CreateMultipart.self)"))
        #expect(!text.contains(#".init(unchecked: "Content-Type")"#))
    }

    @Test(arguments: [("application/json", "JSON"), ("application/x-www-form-urlencoded", "Form")])
    func `beside a body that takes files, a body that takes none is a call of its own`(type: String, word: String) throws {
        let output = try Self.output(
            Self.call(Self.media("multipart/form-data", #"{"type": "object", "properties": {"file": \#(`OpenAPI.Generator.Union Tests`.file)}}"#), Self.media(type, Self.named))
        )

        #expect(output.record.operations["POST /items"] == "items.create(_:)")
        #expect(output.record.operations["POST /items#Content-Type=\(type)"] == "items.create\(word)(_:)")
    }

    @Test
    func `beside a body that takes files, a body that states nothing is a call of its own that takes any JSON`() throws {
        let upload = #"{"type": "object", "properties": {"file": \#(`OpenAPI.Generator.Union Tests`.file)}}"#
        let output = try Self.output(Self.call(Self.media("multipart/form-data", upload), Self.media("application/json")))

        #expect(output.record.operations["POST /items#Content-Type=application/json"] == "items.createJSON(_:)")
        #expect(Self.text(output).contains("func createJSON(_ request: JSON) async"))
    }

    @Test
    func `a second format of a call that is a function takes the name of the format alone`() throws {
        let call = Self.call(Self.media("application/json", Self.named), Self.media("text/csv"))
        let output = try Shop.output(paths: #"{"/items/{id}/cancel": \#(call), "/items/{id}/cancel/note": \#(call)}"#)

        #expect(output.record.operations["POST /items/{id}/cancel"] == "items.cancel.callAsFunction(id:_:)")
        #expect(output.record.operations["POST /items/{id}/cancel#Content-Type=text/csv"] == "items.cancel.csv(id:_:)")
    }

    @Test
    func `the profile names the call of a second format`() throws {
        let call = Self.call(Self.media("application/json", Self.named), Self.media("text/csv"))
        let key = "POST /items#Content-Type=text/csv"
        let output = try Shop.output(paths: #"{"/items": \#(call)}"#, profile: .init(namespace: "Shop", operations: [key: "load"]))

        #expect(output.record.operations[key] == "items.load(_:)")
    }

    @Test
    func `a header that the description gives to one format is asked by the call of that format alone`() throws {
        let header = { (name: String, type: String) in
            #"{"name": "\#(name)", "in": "header", "x-content-types": ["\#(type)"], "schema": {"type": "string"}}"#
        }
        let parameters = #""parameters": [\#(header("X-Rows", "text/csv")), \#(header("X-Depth", "application/json"))], "#
        let output = try Self.output(Self.call(Self.media("application/json", Self.named), Self.media("text/csv"), rest: parameters))
        let contract = try #require(output.contracts["API.Items"])
        let depth = try #require(contract.firstRange(of: "public struct CreateHeaders"))
        let rows = try #require(contract.firstRange(of: "public struct CreateCSVHeaders"))

        #expect(contract[depth.upperBound..<rows.lowerBound].contains("xDepth"))
        #expect(!contract[depth.upperBound..<rows.lowerBound].contains("xRows"))
        #expect(contract[rows.upperBound...].contains(#"{ ["X-Rows"] }"#))
    }
}

extension `OpenAPI.Generator.Body Tests` {

    @Test
    func `lines whose schema is a text are sent as bytes, and win over a later format`() throws {
        let lines = Self.media("application/x-ndjson", #"{"type": "string"}"#)
        let alone = try Self.output(Self.call(lines))
        let both = try Self.output(Self.call(lines, Self.media("text/plain")))

        for output in [alone, both] {
            #expect(output.record.operations["POST /items"] == "items.create(_:)")
            #expect(Self.text(output).contains(#"HTTP.Body.Coded(HTTP.Body.Octets(type: "application", subtype: "x-ndjson"))"#))
        }
        #expect(both.record.operations["POST /items#Content-Type=text/plain"] == "items.createText(_:)")
        #expect(alone.record.operations.count == 1)
    }

    @Test
    func `lines whose schema is a text yield to an earlier format`() throws {
        let output = try Self.output(Self.call(Self.media("text/plain"), Self.media("application/x-ndjson", #"{"type": "string"}"#)))

        #expect(try #require(output.contracts["API.Items"]).contains("func create(_ request: String) async"))
        #expect(output.record.operations["POST /items#Content-Type=application/x-ndjson"] == "items.createNDJSON(_:)")
    }

    @Test(arguments: ["get", "delete", "head"])
    func `a body that states nothing is left out of a call that usually has none`(method: String) throws {
        let output = try Self.output(Self.call(Self.media("application/json"), method: method))

        #expect(output.record.operations["\(method.uppercased()) /items"] == "items.\(method)()")
        #expect(output.gaps.isEmpty)
    }

    @Test
    func `a body that states nothing is any JSON on another call`() throws {
        #expect(Self.text(try Self.output(Self.call(Self.media("application/json")))).contains("func create(_ request: JSON) async"))
    }

    @Test
    func `a form without fields is no body`() throws {
        let output = try Self.output(Self.call(Self.media("application/x-www-form-urlencoded"), Self.media("application/json", Self.named)))

        #expect(output.record.operations["POST /items"] == "items.create()")
        #expect(output.gaps.isEmpty)
    }

    @Test(arguments: [("multipart/form-data", String?.none), ("multipart/related", nil), ("multipart/related", named)])
    func `a body of parts that the description does not state is a gap`(type: String, schema: String?) throws {
        let output = try Self.output(Self.call(Self.media(type, schema)))

        #expect(output.record.operations["POST /items"] == "items.create()")
        #expect(output.gaps.map(\.description) == ["body without a model: POST /items (\(type))"])
    }
}

extension `OpenAPI.Generator.Body Tests` {

    static func markup(_ rest: String) -> String { #"{"xml": {"name": "Item"}, \#(rest)}"# }

    @Test(arguments: [
        (#""type": "object", "properties": {"name": {"type": "string"}}"#, "Shop.API.Items.Request.Create", "Shop.API.Items.Request.Create.markup"),
        (#""type": "object", "additionalProperties": false"#, "Shop.API.Items.Request.Create", "Shop.API.Items.Request.Create.markup"),
        (#""type": "object""#, "XML", "XML.markup"),
        (#""type": "string""#, "String", "String.markup"),
        (#""type": "array", "items": {"type": "string"}"#, "[String]", #"XML.Coder.list("Item", String.markup)"#),
    ])
    func `a required body in XML is a type of its own only where its fields are stated`(schema: String, type: String, coder: String) throws {
        let text = Self.text(try Self.output(Self.call(Self.media("application/xml", Self.markup(schema)), isRequired: true)))

        #expect(text.contains("func create(_ request: \(type)) async"))
        #expect(text.contains("        HTTP.Body.Coded(HTTP.Body.XML(\(coder), as: \"Item\"))\n"))
        #expect(text.contains("public struct Create: Hashable, Sendable, XML.Coded {") == (type == "Shop.API.Items.Request.Create"))
    }

    @Test(arguments: [
        (#""type": "object", "properties": {"name": {"type": "string"}}"#, "Shop.API.Items.Request.Create", "Shop.API.Items.Request.Create.markup"),
        (#""type": "object", "additionalProperties": false"#, "XML", "XML.markup"),
        (#""type": "string""#, "String", "String.markup"),
    ])
    func `a body in XML that may be left out is optional`(schema: String, type: String, coder: String) throws {
        let text = Self.text(try Self.output(Self.call(Self.media("application/xml", Self.markup(schema)))))

        #expect(text.contains("func create(_ request: \(type)?) async"))
        #expect(text.contains("        HTTP.Body.Optional(HTTP.Body.Coded(HTTP.Body.XML(\(coder), as: \"Item\")))\n"))
    }

    @Test
    func `the parts of a body in XML are named after the body, not after the call`() throws {
        let entry = #"{"type": "object", "properties": {"id": {"type": "string"}}}"#
        let text = Self.text(try Self.output(Self.call(Self.media("application/xml", Self.markup(#""type": "array", "items": \#(entry)"#)), isRequired: true)))

        #expect(text.contains("func create(_ request: [Shop.API.Items.Request.CreateBody]) async"))
    }

    @Test(arguments: [
        ("application/xml", ""),
        ("*/xml", ""),
        ("text/xml", #", type: "text", subtype: "xml""#),
        ("application/problem+xml; charset=utf-8", #", type: "application", subtype: "problem+xml""#),
    ])
    func `a body in XML states its media type, unless it is the usual one or an open one`(type: String, stated: String) throws {
        let text = Self.text(try Self.output(Self.call(Self.media(type, Self.markup(#""type": "string""#)), isRequired: true)))

        #expect(text.contains("        HTTP.Body.Coded(HTTP.Body.XML(String.markup, as: \"Item\"\(stated)))\n"))
    }

    @Test(arguments: [
        ("envelope", "Shop.API.Items.Request.Create.markup"),
        ("content", "XML.Coder(XML.Member(W3C.SOAP.Edition.v1_1.body, Shop.API.Items.Request.Create.markup))"),
        ("header", #"XML.Coder(XML.Member("Item", Shop.API.Items.Request.Create.markup, within: W3C.SOAP.Edition.v1_1.header))"#),
        ("body", #"XML.Coder(XML.Member("Item", Shop.API.Items.Request.Create.markup, within: W3C.SOAP.Edition.v1_1.body))"#),
    ])
    func `a body that is a part of a SOAP message stands in its envelope`(part: String, coder: String) throws {
        let schema = #"{"type": "object", "xml": {"name": "Item", "x-soap": {"version": "1.1", "part": "\#(part)"}}, "properties": {"name": {"type": "string"}}}"#
        let text = Self.text(try Self.output(Self.call(Self.media("application/xml", schema), isRequired: true)))

        #expect(text.contains("        HTTP.Body.Coded(HTTP.Body.XML(\(coder), as: W3C.SOAP.Edition.v1_1.envelope))\n"))
    }

    @Test(arguments: [
        (#"{"version": "1.1", "action": "Go"}"#, #""\"Go\"""#, ""),
        (#"{"version": "1.1"}"#, #""\"\"""#, ""),
        (#"{"version": "1.2", "action": "Go"}"#, nil, #", parameters: [("action", "Go")]"#),
        (#"{"version": "1.2"}"#, nil, ""),
        (#"{"version": "2"}"#, nil, ""),
    ])
    func `the action of a SOAP call is a header in edition 1.1 and a parameter of the media type in 1.2`(soap: String, header: String?, parameters: String) throws {
        let call = Self.call(Self.media("application/xml", Self.markup(#""type": "string""#)), isRequired: true, rest: #""x-soap": \#(soap), "#)
        let text = Self.text(try Self.output(call))
        let lines = text.split(separator: "\n").filter { $0.contains("SOAPAction") }

        #expect(lines == (header.map { ["        HTTP.Header.Exact<HTTP.Router.Request>(.init(unchecked: \"SOAPAction\"), .init(unchecked: \($0)))"] } ?? []))
        #expect(text.contains("as: \"Item\"\(parameters)))\n"))
    }
}
