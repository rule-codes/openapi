#if WSDL
    import Byte
    import IETF_RFC_3987
    import IETF_RFC_8259
    import OpenAPI
    import OpenAPI_WSDL
    import Path
    import Testing
    import W3C_WSDL
    import W3C_XML_Schema_2

    @Suite
    struct `OpenAPI.WSDL Tests` {}

    extension `OpenAPI.WSDL Tests` {

        static func document(
            schema: String,
            _ form: String = #"elementFormDefault="qualified""#,
            style: String = "document",
            body: String = #"use="literal""#,
            parts: String = #"<part name="p" element="t:Ask"/>"#,
            version: String = ""
        ) -> String {
            """
            <definitions targetNamespace="urn:t" xmlns="http://schemas.xmlsoap.org/wsdl/" xmlns:s="http://schemas.xmlsoap.org/wsdl/soap\(version)/"
             xmlns:x="http://www.w3.org/2001/XMLSchema" xmlns:t="urn:t"><types><x:schema targetNamespace="urn:t" \(form)>\(schema)</x:schema></types>
            <message name="In">\(parts)</message><message name="Out"><part name="p" element="t:Told"/></message>
            <portType name="P"><operation name="Ask"><input message="t:In"/><output message="t:\(style == "rpc" ? "In" : "Out")"/></operation></portType>
            <binding name="B" type="t:P"><s:binding style="\(style)"/><operation name="Ask"><s:operation soapAction="urn:t/Ask"/>
            <input><s:body \(body)/></input><output><s:body \(body)/></output></operation></binding>
            <service name="S"><port name="B" binding="t:B"><s:address location="https://t.example/a?wsdl=1"/></port></service></definitions>
            """
        }

        static func read(_ text: String, formats: OpenAPI.Map<String> = [:]) throws -> OpenAPI.WSDL {
            try OpenAPI.WSDL([try W3C.WSDL.Document([Byte](utf8: text))], formats: formats)
        }

        static func json(_ text: String) throws -> IETF.RFC.`8259`.Value { try IETF.RFC.`8259`.Decode.parse([Byte](utf8: text)) }

        static let told = #"<x:element name="Told" type="x:string"/>"#

        static func schemas(_ types: String, _ form: String = #"elementFormDefault="qualified""#) throws -> IETF.RFC.`8259`.Value? {
            let read = try read(document(schema: #"<x:element name="Ask" type="t:A"/>"# + told + types, form))
            return read.value["components"]?["schemas"]
        }
    }

    extension `OpenAPI.WSDL Tests` {

        @Test
        func `an operation is a path of its own with its action, its envelope and its address`() throws {
            let read = try Self.read(Self.document(schema: #"<x:element name="Ask" type="x:int"/>"# + Self.told))
            #expect(read.unread.isEmpty)
            #expect(
                read.value["paths"]
                    == (try Self.json(
                        """
                        {"/?wsdl=1#Ask": {"post": {"operationId": "Ask", "x-soap": {"version": "1.1", "action": "urn:t/Ask"},
                          "requestBody": {"required": true, "content": {"text/xml": {"schema": {"type": "integer", "format": "int32",
                            "xml": {"name": "Ask", "namespace": "urn:t", "x-soap": {"version": "1.1", "part": "body"}}}}}},
                          "responses": {"200": {"description": "", "content": {"text/xml": {"schema": {"type": "string",
                            "xml": {"name": "Told", "namespace": "urn:t", "x-soap": {"version": "1.1", "part": "body"}}}}}}}}}}
                        """
                    ))
            )
            #expect(read.value["servers"] == (try Self.json(#"[{"url": "https://t.example/a", "x-name": "origin"}]"#)))
        }

        @Test
        func `SOAP 1_2 has its own media type`() throws {
            let read = try Self.read(Self.document(schema: #"<x:element name="Ask" type="x:int"/>"# + Self.told, version: "12"))
            let post = read.value["paths"]?["/?wsdl=1#Ask"]?["post"]
            #expect(post?["x-soap"]?["version"] == "1.2")
            #expect(post?["requestBody"]?["content"]?.object?.map(\.key) == ["application/soap+xml"])
        }

        @Test
        func `a procedure call is wrapped in an element of its name, whose parts have no namespace`() throws {
            let read = try Self.read(
                Self.document(
                    schema: "",
                    style: "rpc",
                    body: #"use="literal" namespace="urn:c""#,
                    parts: #"<part name="count" type="x:int"/><part name="word" type="x:string"/>"#
                )
            )
            let post = read.value["paths"]?["/?wsdl=1#Ask"]?["post"]
            let schema = post?["requestBody"]?["content"]?["text/xml"]?["schema"]
            #expect(
                schema
                    == (try Self.json(
                        """
                        {"type": "object", "properties": {"count": {"type": "integer", "format": "int32"}, "word": {"type": "string"}}, "required": ["count", "word"],
                         "xml": {"name": "Ask", "prefix": "n0", "namespace": "urn:c", "x-soap": {"version": "1.1", "part": "body"}}}
                        """
                    ))
            )
            #expect(post?["responses"]?["200"]?["content"]?["text/xml"]?["schema"]?["xml"]?["name"] == "AskResponse")
        }

        @Test
        func `what cannot be read is named with its reason`() throws {
            let ask = #"<x:element name="Ask" type="x:int"/>"# + Self.told
            #expect(try Self.read(Self.document(schema: ask, body: #"use="encoded""#)).unread == [.init("Ask", .encoded)])
            let two = #"<part name="p" element="t:Ask"/><part name="q" element="t:Told"/>"#
            #expect(try Self.read(Self.document(schema: ask, parts: two)).unread == [.init("Ask", .parts)])
            let mixed = #"<x:element name="Ask" type="t:A"/><x:complexType name="A" mixed="true" abstract="true"><x:attribute name="a"/></x:complexType>"# + Self.told
            #expect(try Self.read(Self.document(schema: mixed)).unread == [.init("A", .abstract), .init("A", .mixed)])
        }

        @Test
        func `a header the profile leaves out stands in no request and is not named as unread`() throws {
            let header = #"<s:header message="t:Trace" part="p" use="literal"/><s:body use="literal"/>"#
            let text = Self.document(schema: #"<x:element name="Ask" type="x:int"/><x:element name="Trace" type="x:string"/>"# + Self.told)
                .replacing("<portType", with: #"<message name="Trace"><part name="p" element="t:Trace"/></message><portType"#)
                .replacing(#"<s:body use="literal"/>"#, with: header)
            let documents = [try W3C.WSDL.Document([Byte](utf8: text))]
            let kept = try OpenAPI.WSDL(documents)
            #expect(kept.unread == [.init("Ask", .replyHeader("p"))])
            let schema = { (read: OpenAPI.WSDL) in read.value["paths"]?["/?wsdl=1#Ask"]?["post"]?["requestBody"]?["content"]?["text/xml"]?["schema"] }
            #expect(schema(kept)?["properties"]?["Trace"] != nil)
            let left = try OpenAPI.WSDL(documents, omitted: ["Trace"])
            #expect(left.unread.isEmpty)
            #expect(schema(left)?["type"] == "integer")
            #expect(throws: OpenAPI.WSDL.Error.header("Track")) { try OpenAPI.WSDL(documents, omitted: ["Track"]) }
        }

        @Test
        func `an operation whose name another has is read once and named as not read`() throws {
            let text = Self.document(schema: #"<x:element name="Ask" type="x:int"/>"# + Self.told)
                .replacing("</portType>", with: #"<operation name="Ask"><input message="t:In"/></operation></portType>"#)
                .replacing("</binding>", with: #"<operation name="Ask"><s:operation/></operation></binding>"#)
            #expect(try Self.read(text).unread == [.init("Ask", .overloaded)])
        }

        @Test
        func `what is not read is told in words`() {
            let reasons: [OpenAPI.WSDL.Unread.Reason] = [.encoded, .parts, .overloaded, .notification, .replyHeader("Trace"), .abstract, .mixed]
            #expect(
                reasons.map { OpenAPI.WSDL.Unread("Ask", $0).description } == [
                    "not read: Ask, since its use is encoded and not literal",
                    "not read: Ask, since its body is not one element",
                    "not read: Ask, since another operation has its name",
                    "not read: Ask, since the service sends it unasked",
                    "not read: Ask, the header Trace of its reply",
                    "not read: Ask, the types that stand in for it, which a message tells by xsi:type or by another element",
                    "not read: Ask, the text between its elements",
                ]
            )
        }

        @Test
        func `an attribute declared on its own in a namespace stands below a prefix`() throws {
            let types = #"<x:complexType name="A"><x:attribute ref="t:unit" use="required"/></x:complexType><x:attribute name="unit" type="x:string"/>"#
            #expect(
                try Self.schemas(types)
                    == (try Self.json(
                        """
                        {"A": {"type": "object", "properties": {"unit": {"type": "string", "xml": {"attribute": true, "prefix": "n1", "namespace": "urn:t"}}},
                          "required": ["unit"]}}
                        """
                    ))
            )
        }

        @Test
        func `a sequence, a choice, a group and an extension give the properties in their order`() throws {
            let schemas = try Self.schemas(
                """
                <x:complexType name="A"><x:complexContent><x:extension base="t:B"><x:sequence><x:element name="C" type="x:date" nillable="true"/>
                <x:choice maxOccurs="2"><x:element name="D" type="x:boolean"/><x:element name="E" type="t:B"/></x:choice></x:sequence></x:extension></x:complexContent></x:complexType>
                <x:complexType name="B"><x:sequence><x:group ref="t:G"/><x:element name="F" type="x:decimal" maxOccurs="unbounded"/><x:any/></x:sequence><x:attribute name="F" type="x:unsignedInt" use="required"/></x:complexType>
                <x:group name="G"><x:sequence><x:element name="H" type="x:long"/></x:sequence></x:group>
                """
            )
            #expect(
                schemas
                    == (try Self.json(
                        """
                        {"A": {"allOf": [{"$ref": "#/components/schemas/B"}, {"type": "object", "properties": {
                            "C": {"type": "string", "format": "date"}, "D": {"type": "array", "items": {"type": "boolean"}},
                            "E": {"type": "array", "items": {"$ref": "#/components/schemas/B"}}}}]},
                         "B": {"type": "object", "properties": {"H": {"type": "integer", "format": "int64"},
                            "F": {"type": "array", "items": {"type": "string", "format": "decimal"}},
                            "FAttribute": {"type": "integer", "format": "uint32", "xml": {"attribute": true, "name": "F"}}},
                            "required": ["H", "F", "FAttribute"]}}
                        """
                    ))
            )
        }

        @Test
        func `a restriction holds what it states itself and the attributes of its base`() throws {
            let schemas = try Self.schemas(
                """
                <x:complexType name="A"><x:complexContent><x:restriction base="t:B"><x:sequence><x:element name="C" type="x:int"/></x:sequence></x:restriction></x:complexContent></x:complexType>
                <x:complexType name="B"><x:sequence><x:element name="C" type="x:int"/><x:element name="D" type="x:int" minOccurs="0"/></x:sequence><x:attributeGroup ref="t:M"/></x:complexType>
                <x:attributeGroup name="M"><x:attribute name="m"/><x:attribute name="gone" use="prohibited"/><x:anyAttribute/></x:attributeGroup>
                """
            )
            #expect(
                schemas
                    == (try Self.json(
                        """
                        {"A": {"type": "object", "properties": {"C": {"type": "integer", "format": "int32"}, "m": {"type": "string", "xml": {"attribute": true}}}, "required": ["C"]}}
                        """
                    ))
            )
        }

        @Test
        func `text with attributes is a value beside them, and a simple type takes the format the profile gives it`() throws {
            let types = """
                <x:element name="Ask" type="t:A"/>\(Self.told)<x:complexType name="A"><x:simpleContent><x:extension base="t:Code"><x:attribute name="Value" type="t:Kind"/></x:extension></x:simpleContent></x:complexType>
                <x:simpleType name="Code"><x:restriction base="x:string"/></x:simpleType>
                <x:simpleType name="Kind"><x:restriction base="t:Base"><x:enumeration value="a"/><x:enumeration value="b"/></x:restriction></x:simpleType>
                <x:simpleType name="Base"><x:restriction base="x:token"/></x:simpleType>
                """
            let read = try Self.read(Self.document(schema: types), formats: ["Code": "gtin"])
            #expect(
                read.value["components"]?["schemas"]
                    == (try Self.json(
                        """
                        {"A": {"type": "object", "properties": {"content": {"type": "string", "format": "gtin", "xml": {"nodeType": "text"}},
                          "Value": {"$ref": "#/components/schemas/Kind", "xml": {"attribute": true}}}, "required": ["content"]},
                         "Kind": {"type": "string", "enum": ["a", "b"], "x-named": true}}
                        """
                    ))
            )
            #expect(throws: OpenAPI.WSDL.Error.format("Kode")) { try Self.read(Self.document(schema: types), formats: ["Kode": "gtin"]) }
        }

        @Test
        func `elements without a namespace stand below prefixed ones`() throws {
            let types = #"<x:complexType name="A"><x:sequence><x:element name="C" type="x:int"/><x:element name="D" type="x:int" form="qualified"/></x:sequence></x:complexType>"#
            #expect(
                try Self.schemas(types, "")
                    == (try Self.json(
                        """
                        {"A": {"type": "object", "properties": {"C": {"type": "integer", "format": "int32"},
                          "D": {"type": "integer", "format": "int32", "xml": {"prefix": "n1", "namespace": "urn:t"}}}, "required": ["C", "D"]}}
                        """
                    ))
            )
        }

        @Test
        func `a service that cannot be told apart, or a name no document declares, is refused`() throws {
            let text = Self.document(schema: #"<x:element name="Ask" type="x:int"/>"# + Self.told)
            let documents = [try W3C.WSDL.Document([Byte](utf8: text))]
            #expect(throws: OpenAPI.WSDL.Error.service("X", among: ["S"])) { try OpenAPI.WSDL(documents, service: "X") }
            #expect(throws: OpenAPI.WSDL.Error.port("X", among: ["B"])) { try OpenAPI.WSDL(documents, port: "X") }
            #expect(throws: OpenAPI.WSDL.Error.unresolved(.init(namespace: try .init("urn:t"), local: "Ask"))) { try Self.read(Self.document(schema: "")) }
        }

        @Test
        func `the documents a description takes in are read once each, from beside it`() throws {
            var asked: [String] = []
            let files = [
                "a/main.wsdl": #"<definitions xmlns="http://schemas.xmlsoap.org/wsdl/"><import location="../b/part.xsd"/><import location="https://t.example/x"/></definitions>"#,
                "b/part.xsd": #"<schema xmlns="http://www.w3.org/2001/XMLSchema"><include schemaLocation="./more.xsd"/><import namespace="urn:q"/></schema>"#,
                "b/more.xsd": #"<schema xmlns="http://www.w3.org/2001/XMLSchema"><include schemaLocation="part.xsd"/></schema>"#,
            ]
            struct Absent: Swift.Error {}
            let documents = try OpenAPI.WSDL.documents(
                at: "a/main.wsdl",
                reading: { path throws(Absent) in
                    asked.append(path.string)
                    guard let text = files[path.string] else { throw Absent() }
                    return [Byte](utf8: text)
                },
                failing: { _, _ in Absent() }
            )
            #expect(asked == ["a/main.wsdl", "b/part.xsd", "b/more.xsd"])
            #expect(documents.count == 3)
        }
    }
#endif
