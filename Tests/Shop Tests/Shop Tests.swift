#if Compiled
    import Amazon_Event_Stream
    import Amazon_Signature
    import Amazon_Signature_HTTP_Client
    import Byte
    import Coder
    import Command
    import Command_Interface
    import File_System
    import Form
    import HTTP
    import HTTP_Client
    import HTTP_Client_Interface
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_Multipart
    import HTTP_Router_Reply
    import HTTP_Router_Stream
    import HTTP_Router_XML
    import IETF_RFC_3986
    import IETF_RFC_4648
    import IETF_RFC_6750
    import IETF_RFC_8259
    import IETF_RFC_9110
    import JSON
    import Model_Context_Protocol_Interface
    import Model_Context_Protocol_Server
    import Shop
    import Shop_Arguments
    import Standard_Library_Extensions_Test_Support
    import Testing

    @testable import OpenAPI_Interface

    @Suite struct `Shop Tests` {}

    extension `Shop Tests` {

        static let folder = #filePath.split(omittingEmptySubsequences: false, whereSeparator: { $0 == "/" || $0 == "\\" }).dropLast(2).joined(separator: "/")

        static func text(_ path: String) throws -> String? {
            try File(File.Path("\(folder)/\(path)")).read.existing().map { String(decoding: $0.map(\.underlying), as: UTF8.self) }
        }

        static func text(_ request: HTTP.Router.Request) -> String {
            String(decoding: (request.content ?? []).map(\.bitPattern), as: UTF8.self)
        }
    }

    extension `Shop Tests` {

        static let language = OpenAPI.Generator.Profile.FormatType(
            type: "IETF.RFC.`5646`.Tag",
            module: "IETF_RFC_5646",
            json: "JSON_IETF_RFC_5646",
            form: "Form_IETF_RFC_5646"
        )

        @Test
        func `the code compiled here is what the generator writes, indented under the condition`() throws {
            let description = try #require(try Self.text("Fixtures/Shop/openapi.json"))
            let document = try OpenAPI.Document(try IETF.RFC.`8259`.Decode.parse(description.utf8.map { Byte($0) }))
            let profile = OpenAPI.Generator.Profile(namespace: "Shop", formatTypes: ["language": Self.language], arguments: true)
            for module in try OpenAPI.Generator(document, profile: profile).output().modules() {
                for (name, text) in module.files {
                    let lines = text.split(separator: "\n", omittingEmptySubsequences: false).dropLast()
                    let indented = lines.map { $0.isEmpty ? "\n" : "    \($0)\n" }.joined()
                    let written = OpenAPI.Generator.Layout().text("#if Compiled\n" + indented + "#endif\n")
                    #expect(try Self.text("\(module.name)/Generated/Shop.\(name).swift") == written, "\(module.name), \(name)")
                    #expect(written.split(separator: "\n").allSatisfy { $0.count <= 200 }, "\(module.name), \(name)")
                }
            }
        }

        @Test
        func `a merge patch leaves a field out, sets it or clears it, also within an object and a map`() throws {
            let update = Shop.API.Members.Request.Update(
                revision: 3,
                keeper: .removed,
                nickname: .set("Al"),
                address: .set(.init(street: "Main", line: .removed)),
                limits: ["day": 5, "week": nil],
                notes: [.init(street: "Side", line: nil)]
            )
            let call = Shop.API.Call.members(.update(.init(memberId: "7", update)))
            var sent = try Shop.API.router.request(for: call)
            let expected =
                #"{"address":{"line":null,"street":"Main"},"keeper":null,"limits":{"day":5,"week":null},"nickname":"Al","notes":[{"street":"Side"}],"revision":3}"#

            #expect(sent.headers[.contentType].map { $0.text } == ["application/merge-patch+json"])
            #expect(try JSON.parse(Self.text(sent)).serialize(keys: .sorted) == expected)
            #expect(try Shop.API.router.parse(&sent) == call)
        }

        @Test
        func `the call of a merge patch takes the same three states, and keeps what is not named`() async throws {
            let member = try await Shop.Path.stub(at: "/v1/members/7") { sent in
                let text = String(decoding: sent.map(\.bitPattern), as: UTF8.self)
                let isExpected = text == #"{"revision":3,"keeper":"Bo","tags":null}"#
                return Array((isExpected ? #"{"id":"7"}"# : #"{"id":"other"}"#).utf8.map(Byte.init(bitPattern:)))
            }.member("7").update(revision: 3, keeper: .set("Bo"), tags: .removed)

            #expect(member.id == "7")
        }

        @Test
        func `an empty list of a call that deletes is refused before the call is sent`() throws {
            #expect(
                throws: HTTP.Router.Error.refused(.init(.query("keys"), expected: "a list of at least 1", reason: "too few"))
            ) {
                try Shop.API.router.request(for: .gates(.spare(.delete(.init(keys: [])))))
            }
            #expect(try Shop.API.router.request(for: .gates(.spare(.delete(.init())))).target.reference == "/v1/gates/spare")
            #expect(
                try Shop.API.router.request(for: .gates(.spare(.delete(.init(keys: ["a"]))))).target.reference == "/v1/gates/spare?keys=a"
            )
        }

        @Test(arguments: [([], .empty), ([""], .value("")), (["a", "b"], .value("a,b"))] as [([String], Form.Node)])
        func `a joined list writes its elements between commas, and an empty one nothing`(elements: [String], expected: Form.Node) throws {
            var node = Form.Node.empty
            try Shop.Joined<String>.fields.serialize(.init(elements), into: &node)
            #expect(node == expected)
            #expect(Shop.Joined<String>.fields.shape == .array(String.fields.shape, .joined(by: ",")))
        }

        @Test
        func `an object of a multipart body is sent as one part of JSON and read back`() throws {
            let file = HTTP.Body.Multipart.File(name: "a.txt", content: [])
            let call = Shop.API.Call.files(.create(.init(file: file, purpose: "batch", meta: .init(.init(note: "hi")))))
            var sent = try Shop.API.router.request(for: call)
            let text = Self.text(sent)

            #expect(text.contains(#"name="meta""#))
            #expect(text.contains("Content-Type: application/json"))
            #expect(text.contains(#"{"note":"hi"}"#))
            #expect(!text.contains("meta[note]"))
            #expect(try Shop.API.router.parse(&sent) == call)
        }

        @Test
        func `a multipart body without a file is sent with its text field and read back`() throws {
            let call = Shop.API.Call.labels(.create(.init(title: "spring")))
            var sent = try Shop.API.router.request(for: call)

            #expect(Self.text(sent).contains(#"name="title""#))
            #expect(!Self.text(sent).contains("filename="))
            #expect(try Shop.API.router.parse(&sent) == call)
        }

        @Test
        func `a request holds an expandable, a value of its own type, a header record and Base64`() throws {
            let first = Shop.Order(id: "1", buyer: .id("7"))
            let request = Shop.API.Orders.Request.Create(
                id: "2",
                state: .inTransit,
                buyer: .object(.init(.init(name: "Ada"))),
                replaces: Shop.Order(id: "3", replaces: .init(first)),
                attachments: [.init(name: "note", content: .init(bytes: "fo".utf8.map(Byte.init(bitPattern:))))]
            )
            let call = Shop.API.Call.orders(.create(.init(idempotencyKey: "k", xLabel: ["color": "red"]), request))
            let sent = try Shop.API.router.request(for: call)
            #expect(sent.target.reference == "/v1/orders")
            #expect(
                Self.text(sent)
                    == #"{"object":"order","id":"2","state":"in_transit","buyer":{"object":"buyer","name":"Ada"},"replaces":{"object":"order","id":"3","replaces":{"object":"order","id":"1","buyer":"7"}},"attachments":[{"name":"note","content":"Zm8="}]}"#
            )
        }

        @Test(arguments: ["100.50", "10000", "0.00", "0.1"])
        func `an amount stated as a decimal number is sent and read digit for digit`(text: String) throws {
            let request = Shop.API.Samples.Request.Update(cost: try JSON.Decimal(text: text))
            let written: [Byte] = try Shop.API.Samples.Request.Update.coder.serialize(request)

            #expect(String(decoding: written, as: UTF8.self) == #"{"cost":\#(text)}"#)
            #expect(try Shop.API.Samples.Request.Update.coder.parse(#"{"cost":\#(text)}"#) == request)
        }

        @Test
        func `a body offered in three content types has a call for each, told apart by its content type`() throws {
            let bytes = "id\n1".utf8.map(Byte.init(bitPattern:))
            let calls: [(call: Shop.API.Call, type: String, target: String, body: String)] = [
                (.imports(.create(.init(dryRun: true), [.init(id: "1")])), "application/json", "/v1/imports?dry_run=true", #"[{"id":"1"}]"#),
                (.imports(.createNDJSON(.init(), bytes)), "application/x-ndjson", "/v1/imports", "id\n1"),
                (.imports(.createCSV(.init(delimiter: ";"), bytes)), "text/csv", "/v1/imports?delimiter=;", "id\n1"),
            ]
            for (call, type, target, body) in calls {
                var sent = try Shop.API.router.request(for: call)
                #expect(sent.target.reference == target)
                #expect(sent.headers.filter { $0.name == .contentType }.map { "\($0.value)" } == [type])
                #expect(Self.text(sent) == body)
                #expect(try Shop.API.router.parse(&sent) == call)
            }
        }

        @Test
        func `a file offered beside other content types is sent by a call of its own`() throws {
            let file = HTTP.Body.Multipart.File(name: "a.csv", content: [])
            let call = Shop.API.Call.imports(.createMultipart(.init(), .init(file: file)))
            var sent = try Shop.API.router.request(for: call)
            #expect(sent.headers.filter { $0.name == .contentType }.map { "\($0.value)".hasPrefix("multipart/form-data; boundary=") } == [true])
            #expect(try Shop.API.router.parse(&sent) == call)
        }

        @Test
        func `a query is sent with the method QUERY and its body as text`() throws {
            let call = Shop.API.Call.orders(.query("red"))
            let sent = try Shop.API.router.request(for: call)
            #expect(sent.method.rawValue == "QUERY")
            #expect(sent.method.isSafe)
            #expect(sent.target.reference == "/v1/orders")
            #expect(Self.text(sent) == "red")
            #expect(try Shop.API.router.call(for: sent) == call)
        }

        @Test
        func `a form writes a named object that contains itself, as deep as it is given`() throws {
            let filter = Shop.FilterForm(label: "a", except: .init(.init(label: "b")))
            let sent = try Shop.API.router.request(for: .orders(.update(orderId: "2", .init(filter: filter))))
            #expect(Self.text(sent) == "filter%5Blabel%5D=a&filter%5Bexcept%5D%5Blabel%5D=b")
        }

        @Test
        func `a form removes a value, and an enumeration gives the vendor's word`() throws {
            let sent = try Shop.API.router.request(for: .orders(.update(orderId: "2", .init(note: .removed, created: .integer(4)))))
            #expect(Self.text(sent) == "note=&created=4")
            #expect("\(Shop.API.Orders.Request.ListQuery.State.inTransit)" == "in_transit")
            #expect("\(Shop.Order.State.other("lost"))" == "lost")
        }

        @Test
        func `a part of a path that two operations state otherwise is text in both`() throws {
            let id: String = "2"
            let sent = try Shop.API.router.request(for: .orders(.update(orderId: id, .init(note: .set(.gift)))))
            #expect(sent.target.reference == "/v1/orders/2")
        }

        @Test
        func `what the generated coders write, they read`() throws {
            let first = Shop.Order(id: "1", buyer: .id("7"), replaces: .init(.init(id: "0")))
            let order = Shop.Order(id: "2", buyer: .object(.init(.init(name: "Ada"))), replaces: .init(first))
            #expect(try Shop.Order.deserialize(order.json) == order)
            let changes: [Shop.API.Orders.Request.Update] = [.init(note: .removed), .init(note: .set(.gift), created: .object(.init(after: 1)))]
            for change in changes {
                var node = Form.Node.empty
                try Shop.API.Orders.Request.Update.fields.serialize(change, into: &node)
                #expect(try Shop.API.Orders.Request.Update.fields.parse(&node) == change)
            }
            var node = Form.Node.empty
            let query = Shop.API.Orders.Request.ListQuery(tags: ["a", "b"])
            try Shop.API.Orders.Request.ListQuery.fields.serialize(query, into: &node)
            #expect(try Shop.API.Orders.Request.ListQuery.fields.parse(&node) == query)
        }

        @Test
        func `a generated call says which value does not fit, and what was expected`() throws {
            let tooLarge = "18446744073709551616"
            var request = try Shop.API.router.request(for: .counters(.update(counterId: 1, .init(), .init(), .init(value: 1))))
            request.target = try HTTP.Target("/v1/counters/\(tooLarge)")
            #expect(throws: HTTP.Router.Error.refused(.init(.path(3), expected: "UInt64"))) {
                try Shop.API.router.call(for: request)
            }
            request.target = try HTTP.Target("/v1/counters/1?since=\(tooLarge)")
            #expect(throws: HTTP.Router.Error.refused(.init(.query("since"), expected: "UInt64", reason: "invalid value"))) {
                try Shop.API.router.call(for: request)
            }
        }

        @Test
        func `a text of format uint64 holds the largest value, and keeps the text of one that does not fit`() throws {
            let largest = Coder.Text(UInt64.max) { String($0) }
            let sample = Shop.Sample(ceiling: largest)
            let read = try Shop.Sample.deserialize(sample.json)
            #expect(read.ceiling?.value == .max)
            #expect(read.ceiling?.text == "18446744073709551615")

            let call = Shop.API.Call.orders(.update(orderId: "2", .init(quota: largest)))
            var sent = try Shop.API.router.request(for: call)
            #expect(Self.text(sent) == "quota=18446744073709551615")
            #expect(try Shop.API.router.call(for: sent) == call)

            let larger = Coder.Text("18446744073709551616") { (text: String) throws(Shop.Failure) -> UInt64 in UInt64(text) ?? 0 }
            sent.content = "quota=18446744073709551616".utf8.map(Byte.init(bitPattern:))
            #expect(try Shop.API.router.call(for: sent) == .orders(.update(orderId: "2", .init(quota: larger))))

            var node = Form.Node.empty
            try Shop.API.Orders.Request.Update.fields.serialize(.init(quota: largest), into: &node)
            #expect(try Shop.API.Orders.Request.Update.fields.parse(&node).quota?.value == .max)

            node = .empty
            try Shop.API.Orders.Request.Update.fields.serialize(.init(quota: larger), into: &node)
            let held = try Shop.API.Orders.Request.Update.fields.parse(&node).quota
            #expect(held?.value == nil)
            #expect(held?.text == "18446744073709551616")

            let replied = try Shop.Sample.deserialize(Shop.Sample(ceiling: larger).json)
            #expect(replied.ceiling?.value == nil)
            #expect(replied.ceiling?.text == "18446744073709551616")
        }

        static func printed(_ value: Any) -> [String] {
            var dumped = ""
            dump(value, to: &dumped)
            return [String(describing: value), String(reflecting: value), dumped]
        }

        @Test
        func `a value the description calls sensitive is sent, and stands in no text of what holds it`() throws {
            let key = Shop.API.Call.orders(.create(.init(idempotencyKey: "secret-key", xLabel: ["color": "red"]), .init(id: "2")))
            let role = Shop.API.Call.assumeRole(.init(role: "secret-role", tags: [.init(key: "team")]))
            #expect(Self.text(try Shop.API.router.request(for: role)).contains("secret-role"))
            for text in Self.printed(key) + Self.printed(role) { #expect(!text.contains("secret-")) }
            for text in Self.printed(key) { #expect(text.contains("hidden") && text.contains("red")) }

            let prefix = Shop.Grant(kind: .user, filter: .prefix("secret-prefix"))
            for text in Self.printed(prefix) { #expect(!text.contains("secret-") && text.contains("hidden")) }
            #expect(String(describing: Shop.Grant(kind: .user, filter: .size(3))).contains("size(3)"))

            let given = Shop.Sample(mail: .init(text: "ada@shop.example"), token: .init(bytes: "fo".utf8.map(Byte.init(bitPattern:))))
            for text in Self.printed(given) { #expect(text.contains("hidden") && text.contains("ada@shop.example")) }
            for text in Self.printed(Shop.Sample()) { #expect(!text.contains("hidden")) }
        }

        @Test
        func `an upload holds one file and a text field`() throws {
            let file = HTTP.Body.Multipart.File(name: "a.txt", type: nil, content: "hi".utf8.map(Byte.init(bitPattern:)))
            let sent = try Shop.API.router.request(for: .files(.create(.init(file: file, purpose: "batch"))))
            #expect(sent.target.reference == "/v1/files")
            #expect(Self.text(sent).contains("batch"))
        }

        @Test
        func `XML holds an attribute, a wrapped list, a flattened list and a grant of its own type`() throws {
            let parent = Shop.Grant(kind: .group, filter: .size(3))
            let grant = Shop.Grant(kind: .user, tags: ["a", "b"], parts: [1, 2], seal: .init(bytes: "fo".utf8.map(Byte.init(bitPattern:))), parent: .init(parent))
            let sent = try Shop.API.router.request(for: .grants(.replace(grant)))
            let xml = """
                <?xml version="1.0" encoding="UTF-8"?><Grant xmlns="http://shop.example/doc/" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:type="user">\
                <TagSet><Tag>a</Tag><Tag>b</Tag></TagSet><Part>1</Part><Part>2</Part><Seal>Zm8=</Seal>\
                <Parent xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:type="group"><Filter><Size>3</Size></Filter></Parent></Grant>
                """
            #expect(Self.text(sent) == xml)
            var reply = HTTP.Router.Response(status: .ok)
            reply.content = sent.content
            #expect(try Shop.API.Grants.Get.reply.success.parse(&reply) == grant)
            #expect(try Shop.API.router.request(for: .grants(.replace(nil))).content == nil)
        }

        @Test
        func `a call of the Query protocol is a form that names the call, and its reply stands in another element`() throws {
            let call = Shop.API.Call.assumeRole(.init(role: "r", tags: [.init(key: "a"), .init(key: "b")]))
            let sent = try Shop.API.router.request(for: call)
            #expect(sent.target.reference == "/v1")
            #expect(Self.text(sent) == "Action=AssumeRole&Version=1&Role=r&Tags.member.1.Key=a&Tags.member.2.Key=b")
            #expect(try Shop.API.router.call(for: sent) == call)
            var reply = HTTP.Router.Response(status: .ok)
            reply.content = "<AssumeRoleResponse><AssumeRoleResult><Arn>x</Arn></AssumeRoleResult></AssumeRoleResponse>".utf8.map(Byte.init(bitPattern:))
            #expect(try Shop.API.AssumeRole.reply.success.parse(&reply).arn == "x")
        }

        @Test
        func `the largest unsigned 64-bit number is written and read whole in a path, a query, a header and a body`() throws {
            let largest = UInt64.max
            let counter = Shop.API.Counters.Request.Update(value: largest, small: .min, many: .max, size: .max, steps: [largest], status: .pending2)
            let call = Shop.API.Call.counters(.update(.init(counterId: largest, .init(since: largest), .init(xShard: .max), counter)))
            let sent = try Shop.API.router.request(for: call)
            #expect(sent.target.reference == "/v1/counters/18446744073709551615?since=18446744073709551615")
            #expect(
                Self.text(sent)
                    == #"{"value":18446744073709551615,"small":-2147483648,"many":4294967295,"size":18446744073709551615,"steps":[18446744073709551615],"status":"PENDING"}"#
            )
            #expect(try Shop.API.router.call(for: sent) == call)
        }

        private static let gate = "2c4d1f44-4f7b-4b2f-9f6e-7b5b4f5a1234"

        @Test(arguments: [
            (Shop.API.Call.gates(.update(.init(gateId: .init(text: gate)))), HTTP.Method.post, "/v1/gates/\(gate)"),
            (Shop.API.Call.gates(.delete(.init(gateId: .init(text: gate)))), .delete, "/v1/gates/\(gate)"),
            (Shop.API.Call.gates(.open(.init(gateId: .init(text: gate)))), .post, "/v1/gates/\(gate)/open"),
            (Shop.API.Call.gates(.all(.create(.init()))), .post, "/v1/gates/all"),
            (Shop.API.Call.gates(.spare(.delete(.init()))), .delete, "/v1/gates/spare"),
            (Shop.API.Call.gates(.spare(.open(.create(.init())))), .post, "/v1/gates/spare/open"),
        ])
        func `a fixed word wins over a parameter at the same place, and each operation is read back`(
            call: Shop.API.Call,
            method: HTTP.Method,
            path: String
        ) throws {
            let request = try HTTP.request(Shop.API.self, for: call)

            #expect(request.method == method)
            #expect(request.target.reference == path)
            #expect(try HTTP.route(Shop.API.self, request) == call)
        }

        @Test
        func `a number outside its type is refused with its place`() throws {
            func refusal(_ text: String) -> String {
                do throws(JSON.Error) {
                    _ = try Shop.Counter(jsonString: text)
                    return "read"
                } catch {
                    return "\(error)"
                }
            }
            #expect(refusal(#"{"value":18446744073709551615}"#) == "read")
            #expect(refusal(#"{"value":18446744073709551616}"#).contains("value"))
            #expect(refusal(#"{"value":1,"small":2147483648}"#).contains("small"))
            #expect(refusal(#"{"value":1,"steps":[-1]}"#).contains("steps"))

            let call = Shop.API.Call.counters(.update(.init(counterId: 1, .init(since: 1), .init(), .init(value: 1))))
            var sent = try Shop.API.router.request(for: call)
            #expect(try Shop.API.router.call(for: sent) == call)
            for target in ["/v1/counters/18446744073709551616", "/v1/counters/-1", "/v1/counters/1?since=18446744073709551616"] {
                sent.target = try .init(target)
                #expect(throws: HTTP.Router.Error.self, "\(target)") { try Shop.API.router.call(for: sent) }
            }

            var query = try Form.Node(encoded: "since=18446744073709551616")
            #expect(throws: Form.Error.invalid(path: ["since"], value: "18446744073709551616", expected: "UInt64")) {
                try Shop.API.Counters.Request.UpdateQuery.fields.parse(&query)
            }
        }

        @Test
        func `the media type a description leaves open is read and written with the bytes, and without a body`() throws {
            var whole = HTTP.Router.Response(status: .ok)
            whole.headers.append(HTTP.Field(name: .contentType, value: .init(unchecked: "image/jpeg")))
            var head = whole
            whole.content = [1, 2].map { Byte($0) }
            let original = try Shop.API.Raw.Get.reply.success.parse(&whole)
            #expect(original.headers.contentType == "image/jpeg" && original.body.map(\.bitPattern) == [1, 2])
            var written = HTTP.Router.Response(status: .ok)
            try Shop.API.Raw.Get.reply.success.serialize(original, into: &written)
            #expect(written.headers.map(\.value.text) == ["image/jpeg"])
            #expect(try Shop.API.Raw.Head.reply.success.parse(&head).headers.contentType == "image/jpeg")
        }

        @Test
        func `a named server is a function of what its address leaves open`() {
            #expect(Shop.ownOrigin(shopId: "a") == "https://a.eu.shop.example/v1")
            #expect(Shop.ownOrigin(shopId: "a", region: "us") == "https://a.us.shop.example/v1")
        }

        @Test
        func `a streamed call and the whole one differ in the switch and in what they accept`() throws {
            let calls: [(Shop.API.Call, String, String, String?)] = [
                (.chat(.createStream(.init(question: "a"))), "/v1/chat", #"{"question":"a","stream":true}"#, "text/event-stream"),
                (.chat(.create(.init(question: "a"))), "/v1/chat", #"{"question":"a","stream":false}"#, nil),
                (.orders(.progress(.getStream(orderId: "1", .init(after: "x")))), "/v1/orders/1/progress?stream=true&after=x", "", "application/x-ndjson"),
                (.orders(.progress(.get(orderId: "1", .init(after: "x")))), "/v1/orders/1/progress?stream=false&after=x", "", nil),
            ]
            for (call, target, body, accept) in calls {
                let sent = try Shop.API.router.request(for: call)
                #expect(sent.target.reference == target)
                #expect(Self.text(sent) == body)
                #expect(sent.headers[.accept].first?.text == accept)
                #expect(try Shop.API.router.call(for: sent) == call)
            }
            let file = HTTP.Body.Multipart.File(name: "a.txt", type: nil, content: "hi".utf8.map(Byte.init(bitPattern:)))
            for (call, value) in [
                (Shop.API.Call.files(.transcriptStream(fileId: "1", .init(file: file))), "true"),
                (.files(.transcript(fileId: "1", .init(file: file))), "false"),
            ] {
                let sent = try Shop.API.router.request(for: call)
                #expect(Self.text(sent).contains("name=\"stream\""))
                #expect(Self.text(sent).contains("\r\n\r\n\(value)\r\n"))
                #expect(try Shop.API.router.call(for: sent) == call)
            }
        }

        static func shop(replying text: String, as type: String) -> Shop.Path {
            shop(replying: text.utf8.map(Byte.init(bitPattern:)), as: type)
        }

        static func shop(replying bytes: [Byte], as type: String) -> Shop.Path {
            Shop.Path(
                Shop.API(sending: { (_: HTTP.Router.Request) async throws(Shop.Failure) in
                    .init(
                        status: .ok,
                        headers: [HTTP.Field(name: .contentType, value: .init(unchecked: type))],
                        content: bytes
                    )
                })
            )
        }

        private static func tool(_ name: String, replying text: String) throws -> ModelContextProtocol.Server.Tool {
            let api = shop(replying: text, as: "application/json").contract
            return try #require(ModelContextProtocol.Server.Tool.tools(of: api).first { $0.definition.name == name })
        }

        @Test
        func `the generated contract is offered as tools, without the calls that cannot be one`() {
            let api = Self.shop(replying: "", as: "application/json").contract
            #expect(
                ModelContextProtocol.Server.Tool.tools(of: api).map(\.definition.name) == [
                    "counters_update", "orders_list", "orders_create", "orders_query", "orders_update", "orders_notes_get", "orders_progress_get",
                    "status_get", "labels_create", "samples_update", "chat_create", "raw_head", "jobs_create",
                    "gates_update", "gates_delete", "gates_open", "gates_all_create", "gates_spare_delete", "gates_spare_open_create", "imports_create", "receipts_create",
                    "members_get", "members_update",
                ]
            )
        }

        @Test
        func `a tool reads the parts of its call as JSON, and tells their shape`() async throws {
            let tool = try Self.tool("orders_list", replying: "[]")
            #expect(
                JSON(tool.definition.inputSchema)["properties"]["query"]["properties"]["tags"]
                    == (try JSON.parse(#"{"anyOf":[{"type":"array","items":{"type":"string"}},{"type":"null"}]}"#))
            )
            let input = try Shop.API.Orders.List.Input(jsonString: #"{"query":{"state":"open","tags":["a","b"],"filter":{"label":"c"}}}"#)
            #expect(input == .init(.init(state: .open, tags: ["a", "b"], filter: .init(label: "c"))))
            #expect(try Shop.API.Orders.List.Input(jsonString: "{}") == .init(.init()))

            let update = #"{"order_id":"2","request":{"note":null,"created":{"after":4}}}"#
            #expect(try Shop.API.Orders.Update.Input(jsonString: update) == .init(orderId: "2", .init(note: .removed, created: .object(.init(after: 4)))))

            let largest = #"{"counter_id":18446744073709551615,"query":{"since":18446744073709551615},"headers":{"x-shard":1},"request":{"value":1}}"#
            let counter = try Shop.API.Counters.Update.Input(jsonString: largest)
            #expect(counter == .init(counterId: .max, .init(since: .max), .init(xShard: 1), .init(value: 1)))
            #expect(try counter.json.serialize() == largest)
        }

        @Test
        func `a tool answers with the reply, its status and its headers`() async throws {
            let tool = try Self.tool("orders_create", replying: #"{"object":"order","id":"5"}"#)
            let result = await tool.call(try JSON.parse(#"{"headers":{"Idempotency-Key":"k"},"request":{"object":"order","id":"5"}}"#))
            #expect(result.structuredContent.map { JSON($0) }?["body"] == (try JSON.parse(#"{"ok":{"object":"order","id":"5"}}"#)))
        }

        @Test
        func `the generated contract is offered as subcommands`() async throws {
            let api = Self.shop(replying: #"{"object":"buyer","name":"Ada"}"#, as: "application/json").contract
            #expect(Command.Invocation.subcommands(of: api).map(\.name) == ["counters", "orders", "status", "labels", "samples", "chat", "raw", "jobs", "gates", "imports", "receipts", "members"])
            let arguments = ["chat", "create", "--request", #"{"question":"who"}"#]
            let answer = try await Command.Invocation.parse(arguments, of: api, name: "shop").run()
            #expect(try JSON.parse(answer) == Shop.Buyer(name: "Ada").json)
        }

        @Test
        func `the parts of a streamed call are typed, by event, by name and by line`() async throws {
            var answers: [Shop.Answer] = []
            let chat = Self.shop(replying: "data: {\"text\":\"a\"}\n\ndata: {\"text\":\"b\"}\n\n", as: "text/event-stream").chat
            for try await answer in try await chat.createStream(question: "q") { answers.append(answer) }
            #expect(answers == [.init(text: "a"), .init(text: "b")])

            var alerts: [Shop.API.Alerts.Reply.Get] = []
            let named = "event: order\ndata: {\"text\":\"a\"}\n\nevent: done\ndata: bye\n\n"
            for try await alert in try await Self.shop(replying: named, as: "text/event-stream").alerts.get() { alerts.append(alert) }
            #expect(alerts == [.order(.init(data: .init(text: "a"))), .done(.init(data: "bye"))])

            var lines: [Shop.Answer] = []
            let progress = Self.shop(replying: "{\"text\":\"a\"}\n{\"text\":\"b\",\"done\":true}\n", as: "application/x-ndjson").order("1").progress
            for try await line in try await progress.getStream() { lines.append(line) }
            #expect(lines == [.init(text: "a"), .init(text: "b", done: true)])
        }

        @Test
        func `the messages of an event stream are typed parts, in JSON and in XML`() async throws {
            typealias Event = Amazon.EventStream.Event
            let bytes = { (events: [Event]) in try events.flatMap { try $0.message.bytes() } }
            let text = { (text: String) in text.utf8.map(Byte.init(bitPattern:)) }
            let type = "application/vnd.amazon.eventstream"

            var lines: [Shop.Tail] = []
            let tail = try bytes([.event("line", payload: text(#"{"text":"a"}"#)), .event("later", payload: text("{}"))])
            for try await line in try await Self.shop(replying: tail, as: type).tail.get() { lines.append(line) }
            #expect(lines == [.line(.init(text: "a")), .other(["later": [:]])])

            var parts: [Shop.Selection] = []
            let selection = try bytes([
                .event("Records", headers: [.init("Part", .integer(2))], payload: text("a,b")),
                .event("Stats", payload: text("<Scan><Read>7</Read></Scan>")), .event("End"),
            ])
            for try await part in try await Self.shop(replying: selection, as: type).selection.create() { parts.append(part) }
            #expect(parts.count == 3)
            #expect(parts.first == .records(.init(payload: .init(bytes: text("a,b")), part: 2)))
            #expect(parts.dropFirst().first == .stats(.init(details: .init(read: 7))))

            let refused = try bytes([.exception("throttlingException", payload: text("{}"))])
            var iterator = try await Self.shop(replying: refused, as: type).tail.get().makeAsyncIterator()
            await #expect(throws: Shop.Failure.self) { try await iterator.next() }
        }

        actor Wire {
            var sent: [HTTP.Router.Request] = []
            func add(_ request: HTTP.Router.Request) { sent.append(request) }
        }

        @Test(arguments: [
            (
                HTTP.Client.Prefix.written, "https://stream-api.eu.shop.example/v1/watch", "3c22b395bff17b33d32b6fc556386b06120631057bcae21a70f7055c50557133",
                "https://123456789012.api.eu.shop.example/v1/jobs", "25cf5b13117292419f9d7842844f6331c5554ca3edd625b190a872e3d04dc003",
                "https://123456789012.files.eu.shop.example/v1/receipts", "171de0df0780f3fe3516f82e97d20a2d76b17c69cdaac3cd8f88eb1b1b0e49c9"
            ),
            (
                HTTP.Client.Prefix.omitted, "https://api.eu.shop.example/v1/watch", "fe1d1e20c8c5a50bb0c401da80260227a2ca55ea87be2527eb4574b498d5000c",
                "https://api.eu.shop.example/v1/jobs", "92101abefe1f40f08b0d70ad7f02bba2de995590a73d482a15ede2a863e53509",
                "https://api.eu.shop.example/v1/receipts", "d46863063ce3afa4a5819a8768afedf3aedb7677c28261f2335fed55956bcb36"
            ),
        ])
        func `one client sends each call to the host of its operation, signed for that host`(
            prefix: HTTP.Client.Prefix,
            watch: String,
            watched: String,
            jobs: String,
            made: String,
            receipts: String,
            filed: String
        ) async throws {
            let wire = Wire()
            let client = HTTP.Client { request throws(HTTP.Client.Error) in
                await wire.add(request)
                let isWatch = request.target.path?.description == "/v1/watch"
                let type = isWatch ? "application/vnd.amazon.eventstream" : "application/json"
                return .init(
                    status: isWatch ? .accepted : .ok,
                    headers: [
                        HTTP.Field(name: .contentType, value: .init(unchecked: type)),
                        HTTP.Field(name: .init(unchecked: "X-Shard"), value: .init(unchecked: "7")),
                    ],
                    content: isWatch ? [] : request.content
                )
            }
            .signed(
                by: .init(id: "AKIDEXAMPLE", secret: "wJalrXUtnFEMI/K7MDENG+bPxRfiCYEXAMPLEKEY"),
                region: "eu-west-1",
                service: "logs",
                now: { 1_440_938_160 }
            )
            .origin(try IETF.RFC.`3986`.URI("https://api.eu.shop.example"), prefix: prefix)
            let shop = Shop.Path(Shop.API(over: client))
            let reply = try await shop.watch.getReply()
            #expect(reply.status == .accepted)
            #expect(reply.headers.xShard == "7" && reply.headers.contentType == "application/vnd.amazon.eventstream")
            #expect(try await shop.jobs.create(text: "a", xAccount: "123456789012").text == "a")
            #expect(try await shop.receipts.create(text: "a", xAccount: "123456789012").text == "a")
            let sent = await wire.sent
            #expect(sent.map(\.target.reference) == [watch, jobs, receipts])
            #expect(sent.allSatisfy { $0.headers[.init(unchecked: "x-amz-signing-name")].isEmpty })
            let signatures = sent.map { $0.headers[.authorization].first?.text.split(separator: "Signature=").last.map(String.init) }
            #expect(signatures == [watched, made, filed])
            await #expect(throws: Shop.Failure.self) { _ = try await shop.jobs.create(text: "a", xAccount: "evil.example/") }
            await #expect(throws: Shop.Failure.self) { _ = try await shop.receipts.create(text: "a", xAccount: "evil.example/") }
            #expect(await wire.sent.count == 3)
        }

        @Test
        func `a download sends its argument and gives its result as JSON in a header of ASCII alone, beside its bytes`() async throws {
            let shop = Shop.Path(
                Shop.API(sending: { (request: HTTP.Router.Request) async throws(Shop.Failure) in
                    let sent = { (name: String) in request.headers[.init(unchecked: name)].first?.text }
                    guard sent("Shop-API-Arg") == #"{"path":"/caf\u00e9\u007f","size":2}"#, sent("Shop-API-Tags") == #"["\ud83d\ude00"]"# else { throw .unreachable }
                    return .init(
                        status: .ok,
                        headers: [
                            HTTP.Field(name: .init(unchecked: "Shop-API-Result"), value: .init(unchecked: #"{"path": "/caf\u00e9", "size": 2}"#)),
                            HTTP.Field(name: .init(unchecked: "Shop-API-Note"), value: .init(unchecked: #"{"text": "a, b"}"#)),
                        ],
                        content: [Byte(bitPattern: 0), Byte(bitPattern: 255)]
                    )
                })
            )
            let argument = Shop.Zip(path: "/caf\u{E9}\u{7F}", size: 2)
            let reply = try await shop.zips.download.createReply(shopApiArg: argument, shopApiTags: ["\u{1F600}"])

            #expect(reply.headers.shopApiResult == Shop.Zip(path: "/caf\u{E9}", size: 2))
            #expect(reply.headers.shopApiNote?.text == "a, b")
            #expect(reply.body.map(\.bitPattern) == [0, 255])
            #expect(try await shop.zips.download.create(shopApiArg: argument, shopApiTags: ["\u{1F600}"]) == reply.body)
        }

        @Test
        func `a list in a JSON parameter named fields is sent as JSON in the query`() throws {
            let argument = Shop.Zip(path: "/a", size: 2)
            let call = Shop.API.Call.zips(.download(.create(.init(fields: .init([.name, .size])), .init(shopApiArg: argument))))
            var sent = try Shop.API.router.request(for: call)
            #expect(sent.target.reference == "/v1/zips/download?fields=%5B%22name%22,%22size%22%5D")
            #expect(try Shop.API.router.parse(&sent) == call)
        }

        @Test
        func `the status and the headers of a stream are there before its first part`() async throws {
            let line = try Amazon.EventStream.Event.event("line", payload: #"{"text":"a"}"#.utf8.map(Byte.init(bitPattern:))).message.bytes()
            let watch = Self.shop(replying: line, as: "application/vnd.amazon.eventstream").watch
            let reply = try await watch.getReply()
            #expect(reply.status == .ok && reply.headers.contentType == "application/vnd.amazon.eventstream" && reply.headers.xShard == nil)
            for stream in [reply.body, try await watch.get()] {
                var lines: [Shop.Tail] = []
                for try await line in stream { lines.append(line) }
                #expect(lines == [.line(.init(text: "a"))])
            }
        }

        @Test(.hang)
        func `a call whose address is an argument goes there, and takes no key to another host`() async throws {
            let client = try HTTP.Client.answered { request in
                let asked = request.headers[.accept].first?.text == "text/event-stream"
                let key = request.headers[.authorization].first?.description ?? "none"
                let text = "\(key) \(request.target.reference ?? "")"
                let content = asked ? "data: {\"text\":\"\(text)\"}\n\ndata: {\"text\"" : "{\"object\":\"buyer\",\"name\":\"\(text)\"}"
                return .init(
                    status: .ok,
                    headers: [HTTP.Field(name: .contentType, value: .init(unchecked: asked ? "text/event-stream" : "application/json"))],
                    content: content.utf8.map(Byte.init(bitPattern:))
                )
            }
            .bearer(try IETF.RFC.`6750`.Bearer(token: "secret"))
            .origin(try IETF.RFC.`3986`.URI("https://api.eu.shop.example"))
            let shop = Shop.Path(Shop.API(over: client))
            for (address, key) in [("https://files.elsewhere.example/a?s=1", "none"), ("https://api.eu.shop.example/v1/next", "Bearer secret")] {
                let uri = try IETF.RFC.`3986`.URI(address)
                #expect(try await shop.replay.get(url: uri).name == "\(key) \(address)")
                var parts: [String] = []
                await #expect(throws: Shop.Failure.self) {
                    for try await part in try await shop.replay.getStream(url: uri) { parts.append(part.text) }
                }
                #expect(parts == ["\(key) \(address)"])
            }
        }

        @Test
        func `a refused status is written and read, and a failure of the connection has no reply`() throws {
            var reply = HTTP.Router.Response(status: .ok, content: [])
            try Shop.Failure.refusal.serialize(.refused(.badGateway), into: &reply)
            #expect(reply.status == .badGateway)
            #expect(try Shop.Failure.refusal.parse(&reply) == .refused(.badGateway))
            #expect(reply.content == nil)
            for failure in [Shop.Failure.unreachable(HTTP.Router.Error.mismatch), .unreadable(.mismatch)] {
                #expect(throws: HTTP.Router.Error.unprintable) { try Shop.Failure.refusal.serialize(failure, into: &reply) }
            }
            #expect(Shop.Failure.unreachable(HTTP.Router.Error.mismatch) == .unreachable)
            #expect(Shop.Failure.unreadable(.mismatch) == .unreadable)
            reply.status = .ok
            #expect(throws: HTTP.Router.Error.mismatch) { try Shop.Failure.refusal.parse(&reply) }
        }

        @Test
        func `the stub answers at its own address alone`() async {
            await #expect(throws: Shop.Failure.unreachable) { _ = try await Shop.Path.stub(at: "/none").jobs.create(text: "a", xAccount: "1") }
        }
    }
#endif
