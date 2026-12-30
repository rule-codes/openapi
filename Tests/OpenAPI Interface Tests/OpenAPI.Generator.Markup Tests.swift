import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Markup Tests` {}

extension `OpenAPI.Generator.Markup Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    static func operation(
        body: String? = nil,
        required: Bool = true,
        reply: String? = nil,
        type: String = "application/xml"
    ) -> String {
        let request = body.map { #""requestBody": {"required": \#(required), "content": {"\#(type)": {"schema": \#($0)}}}, "# } ?? ""
        let content = reply.map { #", "content": {"\#(type)": {"schema": \#($0)}}"# } ?? ""
        return #"{\#(request)"responses": {"200": {"description": ""\#(content)}}}"#
    }

    static let schemas = ##"""
        {"Grant": {"type": "object", "required": ["Type", "Tags"], "properties": {
            "Type": {"type": "string", "xml": {"name": "type", "prefix": "xsi", "namespace": "http://www.w3.org/2001/XMLSchema-instance", "attribute": true}},
            "Tags": {"type": "array", "xml": {"wrapped": true, "name": "TagSet"}, "items": {"$ref": "#/components/schemas/Tag"}},
            "Parts": {"type": "array", "items": {"type": "integer", "xml": {"name": "Part"}}},
            "Names": {"type": "array", "items": {"type": "string"}},
            "At": {"type": "string", "format": "date-time"},
            "Labels": {"type": "object", "additionalProperties": {"type": "string"}, "xml": {"x-entries": {"name": "entry", "key": "k", "value": "v"}}},
            "Filter": {"$ref": "#/components/schemas/Filter"}}},
         "Tag": {"type": "object", "xml": {"name": "Tag"}, "properties": {"Key": {"type": "string"}}},
         "Filter": {"oneOf": [
            {"type": "object", "properties": {"Prefix": {"type": "string"}}, "required": ["Prefix"], "additionalProperties": false},
            {"type": "object", "properties": {"Tag": {"$ref": "#/components/schemas/Tag"}}, "required": ["Tag"], "additionalProperties": false}]}}
        """##

    static let grant = ##"{"$ref": "#/components/schemas/Grant", "xml": {"name": "Grant", "namespace": "http://example.com/doc/"}}"##

    static let tag = #"XML.Tag("Grant", namespace: "http://example.com/doc/")"#

    static func text(_ output: OpenAPI.Generator.Output) -> String { Shop.all(output).joined() }
}

extension `OpenAPI.Generator.Markup Tests` {

    @Test
    func `a reply in XML is a type with the names, attributes and lists its description states`() throws {
        let output = try Shop.output(paths: #"{"/grant": {"get": \#(Self.operation(reply: Self.grant))}}"#, schemas: Self.schemas)
        let text = Self.text(output)

        #expect(output.gaps.isEmpty)
        #expect(text.contains("public static var reply: HTTP.Reply.Answer<HTTP.Reply.XML<Shop.Grant>, Shop.Failure.Refusal> {"))
        #expect(text.contains(".init(HTTP.Reply.XML(Shop.Grant.markup, as: \(Self.tag)), or: Shop.Failure.refusal)"))
        #expect(text.contains("public struct Grant: Hashable, Sendable, XML.Coded {"))
        #expect(
            text.contains(
                #"type: try XML.Member(attribute: XML.Tag("type", prefix: "xsi", namespace: "http://www.w3.org/2001/XMLSchema-instance"), String.markup).required(in: xml)"#
            )
        )
        #expect(text.contains(#"tags: try XML.Member("TagSet", XML.Coder.list("Tag", Shop.Tag.markup)).required(in: xml)"#))
        #expect(text.contains(#"parts: try XML.Member(each: "Part", Int64.markup).optional(in: xml)"#))
        #expect(text.contains(#"names: try XML.Member(each: "Names", String.markup).optional(in: xml)"#))
        #expect(text.contains(#"at: try XML.Member("At", XML.Coder(form: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>.self)).optional(in: xml)"#))
        #expect(text.contains(#"XML.Member("Labels", XML.Coder.entries("entry", key: "k", value: "v", String.markup))"#))
        #expect(text.contains("public import XML\n"))
        #expect(!text.contains("@Coded("))
    }

    @Test
    func `entries without stated names are named key and value`() throws {
        let labels = #"{"type": "object", "additionalProperties": {"type": "string"}, "xml": {"x-entries": {"name": "entry"}}}"#
        let output = try Shop.output(
            paths: #"{"/grant": {"get": \#(Self.operation(reply: Self.grant))}}"#,
            schemas: #"{"Grant": {"type": "object", "properties": {"Labels": \#(labels)}}}"#
        )

        #expect(Self.text(output).contains(#"XML.Member("Labels", XML.Coder.entries("entry", key: "key", value: "value", String.markup))"#))
    }

    @Test(arguments: [
        (#""a b": {"type": "string"}"#, "a b"),
        (#""Id": {"type": "string", "xml": {"name": "1st"}}"#, "1st"),
        (#""Id": {"type": "string", "xml": {"name": "id", "prefix": "a b"}}"#, "a b:id"),
        (#""Id": {"type": "string", "xml": {"name": "@id", "attribute": true}}"#, "@id"),
        (#""Ids": {"type": "array", "items": {"type": "string", "xml": {"name": "i d"}}}"#, "i d"),
        (#""Ids": {"type": "array", "xml": {"name": "i d", "wrapped": true}, "items": {"type": "string"}}"#, "i d"),
        (#""L": {"type": "object", "additionalProperties": {"type": "string"}, "xml": {"x-entries": {"name": "entry", "key": "a b"}}}"#, "a b"),
        (#""L": {"type": "object", "additionalProperties": {"type": "string"}, "xml": {"x-entries": {"key": "a b"}}}"#, "a b"),
        (#""Ids": {"type": "array", "xml": {"name": "1st", "prefix": "p", "wrapped": true}, "items": {"type": "string"}}"#, "1st"),
    ])
    func `a name that is no XML name is refused`(property: String, name: String) throws {
        #expect(throws: OpenAPI.Generator.Error.description(.unexpected(.string(name), at: JSON_Schema.Location(["xml", "name"])))) {
            try Shop.output(
                paths: #"{"/grant": {"get": \#(Self.operation(reply: Self.grant))}}"#,
                schemas: #"{"Grant": {"type": "object", "properties": {\#(property)}}}"#
            )
        }
    }

    @Test
    func `an element around a reply that is no XML name is refused`() throws {
        let grant = ##"{"$ref": "#/components/schemas/Grant", "xml": {"name": "Grant", "x-within": "a<b"}}"##

        #expect(throws: OpenAPI.Generator.Error.description(.unexpected(.string("a<b"), at: JSON_Schema.Location(["xml", "name"])))) {
            try Shop.output(paths: #"{"/grant": {"get": \#(Self.operation(reply: grant))}}"#, schemas: Self.schemas)
        }
    }

    @Test
    func `a key that the XML does not spell is not checked`() throws {
        let text = ##""#text": {"type": "string", "xml": {"nodeType": "text"}}"##
        let items = #""the ids": {"type": "array", "items": {"type": "string", "xml": {"name": "Id"}}}"#
        let output = try Shop.output(
            paths: #"{"/grant": {"get": \#(Self.operation(reply: Self.grant))}}"#,
            schemas: #"{"Grant": {"type": "object", "properties": {\#(text), \#(items)}}}"#
        )

        #expect(Self.text(output).contains(#"XML.Member(each: "Id", String.markup)"#))
    }

    @Test
    func `the members are written in the order of the description`() throws {
        let output = try Shop.output(
            paths: #"{"/grant": {"get": \#(Self.operation(reply: Self.grant))}}"#,
            schemas: #"{"Grant": {"type": "object", "required": ["B"], "properties": {"A": {"type": "string"}, "B": {"type": "string"}}}}"#
        )
        let text = Self.text(output)
        let first = try #require(text.firstRange(of: #"write(value.a, into: &xml)"#))
        let second = try #require(text.firstRange(of: #"write(value.b, into: &xml)"#))
        #expect(first.lowerBound < second.lowerBound)
        #expect(text.contains("public init(b: String, a: String? = nil)"))
    }

    @Test
    func `a union whose members each allow one key reads the element it finds, and keeps another`() throws {
        let text = Self.text(try Shop.output(paths: #"{"/grant": {"get": \#(Self.operation(reply: Self.grant))}}"#, schemas: Self.schemas))
        #expect(text.contains("public enum Filter: Hashable, Sendable, XML.Coded {"))
        #expect(text.contains(#"if let value = try XML.Member("Prefix", String.markup).optional(in: xml) { return .prefix(value) }"#))
        #expect(text.contains("case other(XML)\n"))
    }

    @Test
    func `a body in XML has the name of its root, and one that may be left out is optional`() throws {
        let output = try Shop.output(
            paths: """
                {"/grant": {"put": \(Self.operation(body: Self.grant))}, "/draft": {"put": \(Self.operation(body: Self.grant, required: false))}}
                """,
            schemas: Self.schemas
        )
        let text = Self.text(output)
        #expect(text.contains("HTTP.Body.Coded(HTTP.Body.XML(Shop.API.Grant.Request.Replace.markup, as: \(Self.tag)))"))
        #expect(text.contains("HTTP.Body.Optional(HTTP.Body.Coded(HTTP.Body.XML(Shop.Grant.markup, as: \(Self.tag))))"))
        #expect(text.contains("public func replace(_ request: Shop.Grant? = nil) async throws(Shop.Failure)"))
        #expect(OpenAPI.Generator.Coverage(output, sources: Shop.all(output)).isComplete)
    }

    private static func asked(_ name: String) -> String {
        let schema = #"{"type": "object", "properties": {"A": {"type": "string"}}, "xml": {"name": "\#(name)", "x-soap": {"version": "1.2", "part": "body"}}}"#
        return """
            {"post": {"operationId": "\(name)", "x-soap": {"version": "1.2", "action": "urn:\(name)"},
              "requestBody": {"required": true, "content": {"application/soap+xml": {"schema": \(schema)}}}, "responses": {"200": {"description": ""}}}}
            """
    }

    @Test
    func `operations at one address are told apart by a mark that is not sent, and by their names in the code`() throws {
        let output = try Shop.output(paths: ##"{"/#Sell": \##(Self.asked("Sell")), "/#Buy": \##(Self.asked("Buy"))}"##)
        let text = Self.text(output)
        #expect(output.record.operations == ["POST /#Sell": "sell(_:)", "POST /#Buy": "buy(_:)"])
        #expect(text.contains(#", type: "application", subtype: "soap+xml", parameters: [("action", "urn:Sell")])"#))
        #expect(!text.contains("#Sell"))
        #expect(!text.contains("SOAPAction"))
        #expect(OpenAPI.Generator.Coverage(output, sources: Shop.all(output)).isComplete)
        let counted = OpenAPI.Generator.Output.counted(output.modules())
        #expect(counted.first?.files["Routes Tests"]?.contains("API.Sell.route\", expected: 10)") == true)
        let missing = Shop.all(output).map { $0.replacing(".API.Buy: HTTP", with: ".API.Bought: HTTP") }
        #expect(OpenAPI.Generator.Coverage(output, sources: missing).missing == ["POST /#Buy"])
    }

    @Test
    func `a fault is a type of the namespace where the description is that of a SOAP service`() throws {
        let value = try IETF.RFC.`8259`.Decode.parse(
            """
            {"openapi": "3.1.0", "info": {"title": "t", "version": "1"}, "x-soap": {"version": "1.1", "fault": "Gone"}, "paths": {},
             "components": {"schemas": {"Gone": {"type": "object", "properties": {"Why": {"type": "string"}}}, "Fault": {"type": "object", "properties": {"A": {"type": "string"}}}}}}
            """.utf8.map { Byte($0) }
        )
        let output = try OpenAPI.Generator(try OpenAPI.Document(value), profile: .init(namespace: "Shop", records: ["Fault"])).output()
        #expect(output.types["Types.Fault"]?.contains("public typealias Fault = W3C.SOAP.Fault<Shop.Gone>") == true)
        #expect(output.record.types["Fault"] == "FaultValue")
    }

    @Test
    func `XML whose root has no name is a gap`() throws {
        let output = try Shop.output(
            paths: #"{"/grant": {"get": \#(Self.operation(reply: #"{"type": "array", "items": {"type": "string"}}"#))}}"#
        )
        #expect(output.gaps.map(\.description) == ["reply without a model: GET /grant (application/xml)"])
    }

    @Test
    func `a schema that is read as JSON and as XML gives a type for each`() throws {
        let tag = ##"{"$ref": "#/components/schemas/Tag"}"##
        let output = try Shop.output(
            paths: #"{"/a": {"get": \#(Shop.operation(reply: tag))}, "/b": {"get": \#(Self.operation(reply: tag))}}"#,
            schemas: Self.schemas
        )
        let text = Self.text(output)
        #expect(text.contains("public struct Tag: Hashable, Sendable, JSON.Coded {"))
        #expect(text.contains("public struct TagXML: Hashable, Sendable, XML.Coded {"))
        #expect(output.record.types["Tag (xml)"] == "TagXML")
    }
}

extension `OpenAPI.Generator.Markup Tests` {

    static let ask = #"""
        {"operationId": "AssumeRole",
         "requestBody": {"required": true, "content": {"application/x-www-form-urlencoded": {"x-style": "dotted", "schema": {
            "type": "object", "required": ["Action", "Version", "RoleArn"], "properties": {
              "Action": {"type": "string", "const": "AssumeRole"}, "Version": {"type": "string", "const": "2011-06-15"},
              "RoleArn": {"type": "string"},
              "Tags": {"type": "array", "xml": {"wrapped": true}, "items": {"type": "object", "xml": {"name": "member"}, "properties": {"Key": {"type": "string"}}}},
              "Keys": {"type": "array", "items": {"type": "string"}, "xml": {"name": "Key"}}}}}}},
         "responses": {"200": {"description": "", "content": {"text/xml": {"schema":
            {"type": "object", "xml": {"name": "AssumeRoleResult", "x-within": "AssumeRoleResponse", "namespace": "http://example.com/"},
             "properties": {"Arn": {"type": "string"}}}}}}}}
        """#

    @Test
    func `a call of the Query protocol is a dotted form that carries the call's name, and answers in XML`() throws {
        let output = try Shop.output(paths: #"{"/?Action=AssumeRole&Version=2011-06-15": {"post": \#(Self.ask)}}"#)
        let text = Self.text(output)

        #expect(output.record.operations["POST /?Action=AssumeRole&Version=2011-06-15"] == "assumeRole(_:)")
        #expect(
            text.contains(
                #"HTTP.Body.form(Shop.API.Request.AssumeRole.self, in: .dotted, marks: ["Action": "AssumeRole", "Version": "2011-06-15"])"#
            )
        )
        #expect(!text.contains("HTTP.Query.Pair("))
        #expect(!text.contains("public let action"))
        #expect(text.contains("public init(roleArn: String, tags: [Shop.API.Request.AssumeRole.Tags]? = nil, keys: [String]? = nil)"))
        #expect(
            text.contains(
                #"Form.Member("Tags", Form.Optional(Form.Numbered(Shop.API.Request.AssumeRole.Tags.fields, under: "member"))).read(from: node)"#
            )
        )
        #expect(text.contains(#"Form.Member("Key", Form.Optional(Form.Numbered(String.fields))).read(from: node)"#))
        #expect(text.contains(#"as: "AssumeRoleResult", within: XML.Tag("AssumeRoleResponse", namespace: "http://example.com/"))"#))
        let coverage = OpenAPI.Generator.Coverage(output, sources: Shop.all(output))
        #expect(coverage.isComplete)
        #expect(coverage.foreign.isEmpty)
    }

    @Test
    func `the counts of a call of the Query protocol hold its marks, and its reply within another element`() throws {
        let output = try Shop.output(paths: #"{"/?Action=AssumeRole&Version=2011-06-15": {"post": \#(Self.ask)}}"#)
        let text = try #require(OpenAPI.Generator.Output.counted(output.modules()).first?.files["Routes Tests"])

        #expect(text.contains("Self.record(\"ShopContracts.API.AssumeRole.route\", expected: 2)"))
        #expect(text.contains("Self.record(\"ShopContracts.API.AssumeRole.reply\", expected: 5)"))
    }

    @Test
    func `a query that holds the operation's own name gives the call that name`() throws {
        let get = #"{"operationId": "GetOrder", "responses": {}}"#
        let output = try Shop.output(paths: #"{"/orders?x-id=GetOrder": {"get": \#(get)}, "/orders?archive": {"get": \#(get)}}"#)
        #expect(output.record.operations["GET /orders?x-id=GetOrder"] == "orders.getOrder()")
        #expect(output.record.operations["GET /orders?archive"] == "orders.getArchive()")
    }

    @Test(arguments: [(#"{"type": "object"}"#, true), (#"{"type": "string"}"#, false)])
    func `an open object is named by its schema, and a text needs a name of its own`(schema: String, isNamed: Bool) throws {
        let free = ##"{"$ref": "#/components/schemas/Free"}"##
        let output = try Shop.output(paths: #"{"/free": {"get": \#(Self.operation(reply: free))}}"#, schemas: #"{"Free": \#(schema)}"#)

        #expect(Self.text(output).contains(#"as: "Free")"#) == isNamed)
        #expect(output.gaps.isEmpty == isNamed)
    }
}
