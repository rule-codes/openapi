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
    struct `OpenAPI.WSDL.Writer Tests` {}

    extension `OpenAPI.WSDL.Writer Tests` {

        private typealias Base = `OpenAPI.WSDL Tests`

        private static let ask = #"<x:element name="Ask" type="x:int"/>"# + Base.told

        private static func unresolved(_ local: String) throws -> OpenAPI.WSDL.Error {
            .unresolved(.init(namespace: try .init("urn:t"), local: local))
        }

        private static func post(_ read: OpenAPI.WSDL) -> IETF.RFC.`8259`.Value? { read.value["paths"]?["/?wsdl=1#Ask"]?["post"] }

        private static func request(_ read: OpenAPI.WSDL) -> IETF.RFC.`8259`.Value? {
            post(read)?["requestBody"]?["content"]?["text/xml"]?["schema"]
        }

        private static let undeclared: [(stated: String, changed: String, local: String)] = [
            (#"<operation name="Ask"><s:operation"#, #"<operation name="Tell"><s:operation"#, "Tell"),
            (#"<message name="In">"#, #"<message name="On">"#, "In"),
            (#"<port name="B" binding="t:B">"#, #"<port name="B" binding="t:C">"#, "C"),
            (#"<binding name="B" type="t:P">"#, #"<binding name="B" type="t:Q">"#, "Q"),
            (#"<s:body use="literal"/>"#, #"<s:body use="literal"/><s:header message="t:In" part="none" use="literal"/>"#, "In"),
        ]

        @Test(arguments: Self.undeclared)
        func `a service that names what no document declares is refused`(stated: String, changed: String, local: String) throws {
            let text = Base.document(schema: Self.ask)
            #expect(text.contains(stated))
            let error = try Self.unresolved(local)
            #expect(throws: error) { try Base.read(text.replacing(stated, with: changed)) }
        }

        @Test
        func `an operation the service begins is not read`() throws {
            let (input, output) = (#"<input message="t:In"/>"#, #"<output message="t:Out"/>"#)
            let text = Base.document(schema: Self.ask)
            for changed in [output + input, output] {
                let read = try Base.read(text.replacing(input + output, with: changed))
                #expect(read.unread == [.init("Ask", .notification)])
                #expect(read.value["paths"]?.object?.isEmpty == true)
            }
        }

        @Test
        func `a message without parts is an empty body, and a reply without them has no content`() throws {
            let text = Base.document(schema: Self.ask, parts: "")
                .replacing(#"<message name="Out"><part name="p" element="t:Told"/></message>"#, with: #"<message name="Out"/>"#)
            let read = try Base.read(text)
            #expect(read.unread.isEmpty)
            #expect(
                Self.request(read)
                    == (try Base.json(
                        #"{"type": "object", "additionalProperties": false, "xml": {"name": "Body", "x-soap": {"version": "1.1", "part": "content"}}}"#
                    ))
            )
            #expect(Self.post(read)?["responses"] == (try Base.json(#"{"200": {"description": ""}}"#)))
        }

        @Test
        func `an operation without a reply, or whose reply is an empty element, has no content`() throws {
            let text = Base.document(schema: Self.ask).replacing(#"<output message="t:Out"/>"#, with: "")
            let types = #"<x:element name="Ask" type="x:int"/><x:element name="Told" type="t:N"/><x:complexType name="N"><x:sequence/></x:complexType>"#
            for text in [text, Base.document(schema: types)] {
                #expect(Self.post(try Base.read(text))?["responses"] == (try Base.json(#"{"200": {"description": ""}}"#)))
            }
        }

        @Test
        func `only an element whose type holds neither elements nor attributes is empty`() throws {
            func request(_ type: String) throws -> IETF.RFC.`8259`.Value? {
                Self.request(try Base.read(Base.document(schema: #"<x:element name="Ask">\#(type)</x:element>"# + Base.told)))
            }
            #expect(try request("<x:complexType/>")?["additionalProperties"] == false)
            #expect(try request("<x:complexType><x:sequence/></x:complexType>")?["additionalProperties"] == false)
            for type in [
                #"<x:complexType><x:attribute name="a"/></x:complexType>"#,
                #"<x:complexType><x:sequence><x:element name="C" type="x:int"/></x:sequence></x:complexType>"#,
                #"<x:complexType><x:simpleContent><x:extension base="x:int"/></x:simpleContent></x:complexType>"#,
            ] {
                #expect(try request(type)?["$ref"] == "#/components/schemas/Ask")
            }
        }

        @Test
        func `an operation whose reply cannot be read is not written`() throws {
            let text = Base.document(schema: Self.ask).replacing(#"<output><s:body use="literal"/>"#, with: #"<output><s:body use="encoded"/>"#)
            let read = try Base.read(text)
            #expect(read.unread == [.init("Ask", .encoded)])
            #expect(read.value["paths"]?.object?.isEmpty == true)
        }

        @Test
        func `a procedure call whose part is an element is not read`() throws {
            #expect(try Base.read(Base.document(schema: Self.ask, style: "rpc")).unread == [.init("Ask", .parts)])
        }

        @Test
        func `the parts a body names are its own, and those of its headers are not`() throws {
            let two = #"<part name="p" element="t:Ask"/><part name="q" element="t:Told"/>"#
            let named = Base.document(schema: Self.ask, parts: two)
                .replacing(#"<input><s:body use="literal"/>"#, with: #"<input><s:body use="literal" parts="p"/>"#)
            #expect(try Base.read(named).unread.isEmpty)
            let header = #"use="literal"/><s:header message="t:In" part="q" use="literal""#
            let headed = try Base.read(Base.document(schema: Self.ask, body: header, parts: two))
            #expect(headed.unread == [.init("Ask", .replyHeader("q"))])
            let schema = Self.request(headed)
            #expect(schema?["properties"]?.object?.map(\.key) == ["Told", "body"])
            #expect(schema?["required"] == ["body"])
            #expect(schema?["xml"]?["x-soap"]?["part"] == "envelope")
            #expect(schema?["properties"]?["Told"]?["xml"]?["x-soap"]?["part"] == "header")
        }

        @Test
        func `a header that names a type and no element stands in no request`() throws {
            let text = Base.document(schema: Self.ask, body: #"use="literal"/><s:header message="t:Trace" part="p" use="literal""#)
                .replacing("<portType", with: #"<message name="Trace"><part name="p" type="x:string"/></message><portType"#)
            let read = try Base.read(text)
            #expect(read.unread == [.init("Ask", .replyHeader("p"))])
            #expect(Self.request(read)?["type"] == "integer")
        }

        @Test
        func `the elements of the faults make one detail, under a name no type has`() throws {
            let types = """
                \(Self.ask)<x:element name="Lost" type="x:string"/><x:element name="Odd" type="t:FaultDetail"/>
                <x:complexType name="FaultDetail"><x:sequence><x:element name="C" type="x:int"/></x:sequence></x:complexType>
                """
            let messages = """
                <message name="L"><part name="a" type="x:string"/><part name="b" element="t:Lost"/></message>
                <message name="M"><part name="b" element="t:Lost"/><part name="c" element="t:Odd"/></message><portType
                """
            let text = Base.document(schema: types).replacing("<portType", with: messages)
                .replacing(#"<output message="t:Out"/>"#, with: #"<output message="t:Out"/><fault name="L" message="t:L"/><fault name="M" message="t:M"/>"#)
            let read = try Base.read(text)
            #expect(read.value["x-soap"] == (try Base.json(#"{"version": "1.1", "fault": "FaultDetails"}"#)))
            #expect(
                read.value["components"]?["schemas"]?["FaultDetails"]
                    == (try Base.json(
                        """
                        {"type": "object", "properties": {"Lost": {"type": "string", "xml": {"name": "Lost", "namespace": "urn:t"}},
                          "Odd": {"$ref": "#/components/schemas/FaultDetail", "xml": {"name": "Odd", "namespace": "urn:t"}}}}
                        """
                    ))
            )
            #expect(read.value["components"]?["schemas"]?["FaultDetail"]?["properties"]?["C"] != nil)
        }

        @Test
        func `a parameter of the profile is on every call, with the name of its operation filled in`() throws {
            let documents = [try W3C.WSDL.Document([Byte](utf8: Base.document(schema: Self.ask)))]
            let parameter = try Base.json(#"{"name": "X-Call", "in": "header", "schema": {"const": "{operation}!", "x": [1]}}"#)
            let read = try OpenAPI.WSDL(documents, parameters: [parameter])
            #expect(Self.post(read)?["parameters"] == (try Base.json(#"[{"name": "X-Call", "in": "header", "schema": {"const": "Ask!", "x": [1]}}]"#)))
        }

        @Test
        func `a service without an address has no server and no query`() throws {
            let read = try Base.read(Base.document(schema: Self.ask).replacing(#"<s:address location="https://t.example/a?wsdl=1"/>"#, with: ""))
            #expect(read.value["servers"] == nil)
            #expect(read.value["paths"]?.object?.map(\.key) == ["/#Ask"])
        }

        @Test
        func `of two ports with the same operations the older SOAP is taken, and others have to be named`() throws {
            let text = Base.document(schema: Self.ask, version: "12")
            let start = try #require(text.firstRange(of: "<binding"))
            let end = try #require(text.firstRange(of: "</binding>"))
            let older = text[start.lowerBound..<end.upperBound]
                .replacing(#"name="B""#, with: #"name="C" xmlns:s="http://schemas.xmlsoap.org/wsdl/soap/""#)
            func both(_ binding: String) -> String {
                text.replacing("<service", with: binding + "<service").replacing("</service>", with: #"<port name="C" binding="t:C"/></service>"#)
            }
            #expect(try Base.read(both(String(older))).value["x-soap"]?["version"] == "1.1")
            let documents = [try W3C.WSDL.Document([Byte](utf8: both(String(older))))]
            #expect(try OpenAPI.WSDL(documents, port: "B").value["x-soap"]?["version"] == "1.2")
            let apart = both(String(older.replacing("t:P", with: "t:Q"))).replacing("<portType", with: #"<portType name="Q"/><portType"#)
            #expect(throws: OpenAPI.WSDL.Error.port(nil, among: ["B", "C"])) { try Base.read(apart) }
            #expect(try Base.read(both(#"<binding name="C" type="t:P"/>"#)).value["x-soap"]?["version"] == "1.2")
        }

        @Test
        func `what is wrong with a description is told in words`() throws {
            #expect(OpenAPI.WSDL.Error.service(nil, among: ["S", "T"]).description == "the profile has to name one service; the description has S, T")
            #expect(OpenAPI.WSDL.Error.port("X", among: []).description == "there is no SOAP port X; the description has none")
            #expect(try Self.unresolved("Ask").description.hasSuffix("Ask is named, but no document that was read declares it"))
            #expect(OpenAPI.WSDL.Error.format("Code").description == "the profile gives Code a format, but no simple type has that name")
            #expect(OpenAPI.WSDL.Error.header("Trace").description == "the profile leaves out the header Trace, but no operation has it")
            #expect(throws: OpenAPI.WSDL.Error.service(nil, among: [])) { try OpenAPI.WSDL([]) }
        }

        private struct Refused: Swift.Error, Equatable { let path: String }

        private static func asked(_ files: [String: String]) throws -> [String] {
            var asked: [String] = []
            _ = try OpenAPI.WSDL.documents(
                at: "a.wsdl",
                reading: { path throws(Refused) in
                    asked.append(path.string)
                    return [Byte](utf8: files[path.string] ?? "")
                },
                failing: { path, _ in Refused(path: path.string) }
            )
            return asked
        }

        @Test
        func `a place that is no path is not read, and a file that is no description is named`() throws {
            func importing(_ location: String) -> String {
                #"<definitions xmlns="http://schemas.xmlsoap.org/wsdl/"><import location="\#(location)"/></definitions>"#
            }
            #expect(try Self.asked(["a.wsdl": importing(".")]) == ["a.wsdl"])
            #expect(throws: Refused(path: "../b.wsdl")) { try Self.asked(["a.wsdl": importing("../b.wsdl")]) }
        }
    }
#endif
