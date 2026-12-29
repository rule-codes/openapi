#if Compiled && WSDL
    import Byte
    import Depot
    import File_System
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import IETF_RFC_8259
    import IETF_RFC_9110
    @testable import OpenAPI_Interface
    import OpenAPI_WSDL
    import Path
    import Testing
    import W3C_SOAP
    import XML

    @Suite struct `Depot Tests` {}

    extension `Depot Tests` {

        private static func text(_ path: String) throws -> String? {
            let root = String(#filePath).split(separator: "/", omittingEmptySubsequences: false).dropLast(2).joined(separator: "/")
            return try File(File.Path("\(root)/\(path)")).read.existing().map { String(decoding: $0.map(\.underlying), as: UTF8.self) }
        }

        private static func bytes(_ path: String) throws -> [Byte] { [Byte](utf8: try #require(try text(path))) }

        private static func envelope(_ body: String) -> String {
            #"<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"><s:Body>\#(body)</s:Body></s:Envelope>"#
        }

        private static func depot(_ status: IETF.RFC.`9110`.Status = .ok, replying text: String = "") -> Depot.Path {
            Depot.Path(
                Depot.API(sending: { (_: HTTP.Router.Request) async throws(Depot.Failure) in
                    .init(status: status, headers: [], content: [Byte](utf8: text))
                })
            )
        }

        private static func sent(_ call: Depot.API.Call) throws -> (request: HTTP.Router.Request, body: String) {
            let request = try Depot.API.router.request(for: call)
            return (request, String(decoding: (request.content ?? []).map(\.bitPattern), as: UTF8.self))
        }
    }

    extension `Depot Tests` {

        @Test
        func `the code compiled here is what the generator writes, indented under the condition`() throws {
            let profile = try OpenAPI.Generator.Profile(try IETF.RFC.`8259`.Decode.parse(try Self.bytes("Fixtures/Depot/profile.json")))
            let service = try #require(profile.wsdl)
            let documents = try OpenAPI.WSDL.documents(
                at: "Fixtures/Depot/depot.wsdl",
                reading: { path throws(any Swift.Error) in try Self.bytes(path.string) },
                failing: { _, error in error }
            )
            let wsdl = try OpenAPI.WSDL(
                documents,
                service: service.name,
                port: service.port,
                formats: service.formats,
                parameters: service.parameters,
                omitted: service.omitted
            )
            #expect(wsdl.unread == [.init("Export", .encoded)])
            let output = try OpenAPI.Generator(try OpenAPI.Document(try profile.description(wsdl.value)), profile: profile).output()
            let modules = output.modules()
            #expect(output.gaps.isEmpty)
            #expect(OpenAPI.Generator.Coverage(output, sources: modules.flatMap { $0.files.map(\.element) }).isComplete)
            let counts = OpenAPI.Generator.Output.counted(modules).flatMap { $0.files.map(\.element) }.joined()
            for (name, count) in [("AddItem.route", 2), ("FindItems.route", 10), ("AddItem.reply", 8)] {
                #expect(counts.contains("Self.record(\"DepotContracts.API.\(name)\", expected: \(count))"))
            }
            for module in modules {
                for (name, text) in module.files {
                    let lines = text.split(separator: "\n", omittingEmptySubsequences: false).dropLast()
                    let indented = lines.map { $0.isEmpty ? "\n" : "    \($0)\n" }.joined()
                    let written = OpenAPI.Generator.Layout().text("#if Compiled\n" + indented + "#endif\n")
                    #expect(try Self.text("\(module.name)/Generated/Depot.\(name).swift") == written, "\(module.name), \(name)")
                }
            }
        }

        @Test
        func `a call is one envelope with its header, its action and the vendor's own header and query`() throws {
            let item = Depot.ItemType(
                title: "Lamp",
                price: .init(value: .init(text: "12.50"), currency: "EUR"),
                barcode: .init(text: "4006381333931"),
                condition: .new,
                part: [.init(title: "Bulb", price: .init(value: .init(text: "1"), currency: "EUR"))],
                id: "7"
            )
            #expect(item.barcode?.value != nil)
            let call = Depot.API.Call.addItem(
                .init(xDepotSite: "nl"),
                .init(body: .init(item: item, version: "2"), credentials: .init(token: "t"))
            )
            let (request, body) = try Self.sent(call)
            #expect(request.target.reference == "/soap?call=AddItem")
            #expect(request.headers[.contentType].map(\.text) == ["text/xml"])
            #expect(request.headers[.init(unchecked: "SOAPAction")].map(\.text) == ["\"\""])
            #expect(request.headers[.init(unchecked: "X-Depot-Site")].map(\.text) == ["nl"])
            #expect(
                body == """
                    <?xml version="1.0" encoding="UTF-8"?>\
                    <soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/">\
                    <soap:Header><Credentials xmlns="urn:depot:messages"><Token>t</Token></Credentials></soap:Header>\
                    <soap:Body><AddItemRequest xmlns="urn:depot:messages"><Version>2</Version>\
                    <Item id="7"><Title>Lamp</Title><Barcode>4006381333931</Barcode><Price currency="EUR">12.50</Price><Condition>New</Condition>\
                    <Part><Title>Bulb</Title><Price currency="EUR">1</Price></Part></Item></AddItemRequest></soap:Body></soap:Envelope>
                    """
            )
            #expect(try Depot.API.router.call(for: request) == call)
        }

        @Test
        func `an element without content and a header that is left out send an envelope all the same`() throws {
            let (request, body) = try Self.sent(.ping(.init(xDepotSite: "nl"), .init()))
            #expect(request.headers[.init(unchecked: "SOAPAction")].map(\.text) == ["\"urn:depot/Ping\""])
            #expect(body.hasSuffix(#"<soap:Body><Ping xmlns="urn:depot:messages"/></soap:Body></soap:Envelope>"#))
            #expect(!body.contains("soap:Header"))
        }

        @Test
        func `a reply is what the body of its envelope holds`() async throws {
            let depot = Self.depot(
                replying: Self.envelope(
                    """
                    <d:FindItemsResponse xmlns:d="urn:depot:messages"><d:Item id="7"><d:Title>Lamp</d:Title><d:Price currency="EUR"> 12.50</d:Price>\
                    <d:Condition>Mended</d:Condition><d:Picture>https://a.example/1</d:Picture><d:Added/></d:Item><d:Total>1</d:Total></d:FindItemsResponse>
                    """
                )
            )
            let found = try await depot.findItems(.init(xDepotSite: "nl"), .init(words: "lamp"))
            #expect(found.total == 1)
            let item = try #require(found.item?.first)
            #expect(item.id == "7")
            #expect(item.price.currency == "EUR")
            #expect(item.condition == .other("Mended"))
            #expect(item.picture?.map(\.text) == ["https://a.example/1"])
            #expect(item.part == nil)
            try await Self.depot(replying: Self.envelope("<PingResponse/>")).ping(.init(xDepotSite: "nl"), .init())
        }

        @Test
        func `a fault is a failure with the detail its type states`() async throws {
            let fault = Self.envelope(
                """
                <s:Fault><faultcode>s:Client</faultcode><faultstring>No</faultstring><detail><Refused xmlns="urn:depot:messages"><Reason>sold</Reason></Refused></detail></s:Fault>
                """
            )
            let stated = Depot.Fault(code: "s:Client", reason: "No", detail: .init(refused: .init(reason: "sold")))
            await #expect(throws: Depot.Failure.fault(stated)) {
                try await Self.depot(.internalServerError, replying: fault).ping(.init(xDepotSite: "nl"), .init())
            }
            await #expect(throws: Depot.Failure.refused(.badGateway)) {
                try await Self.depot(.badGateway, replying: "<html>").ping(.init(xDepotSite: "nl"), .init())
            }
        }

        @Test
        func `a refused status is written and read, and a failure of the connection has no reply`() throws {
            var reply = HTTP.Router.Response(status: .ok, content: [])
            try Depot.Failure.refusal.serialize(.refused(.badGateway), into: &reply)
            #expect(reply.status == .badGateway)
            #expect(try Depot.Failure.refusal.parse(&reply) == .refused(.badGateway))
            #expect(reply.content == nil)
            for failure in [Depot.Failure.unreachable(HTTP.Router.Error.mismatch), .unreadable(.mismatch)] {
                #expect(throws: HTTP.Router.Error.unprintable) { try Depot.Failure.refusal.serialize(failure, into: &reply) }
            }
            #expect(Depot.Failure.unreachable(HTTP.Router.Error.mismatch) == .unreachable)
            #expect(Depot.Failure.unreadable(.mismatch) == .unreadable)
            reply.status = .ok
            #expect(throws: HTTP.Router.Error.mismatch) { try Depot.Failure.refusal.parse(&reply) }
        }

        @Test
        func `a fault is written in an envelope and read from it, and an envelope or a reply without one is a refused status`() throws {
            let fault = Depot.Failure.fault(.init(code: "s:Client", reason: "No", detail: .init(refused: .init(reason: "sold"))))
            var reply = HTTP.Router.Response(status: .ok, content: [])
            try Depot.Failure.refusal.serialize(fault, into: &reply)
            #expect(reply.status == .internalServerError)
            #expect(try Depot.Failure.refusal.parse(&reply) == fault)
            #expect(try Depot.Failure.refusal.parse(&reply) == .refused(.internalServerError))
            #expect(throws: HTTP.Router.Error.unprintable) {
                try Depot.Failure.refusal.serialize(.fault(.init(code: "\u{1}", reason: "No")), into: &reply)
            }
            reply.content = [Byte](utf8: Self.envelope("<Other/>"))
            #expect(try Depot.Failure.refusal.parse(&reply) == .refused(.internalServerError))
        }
    }
#endif
