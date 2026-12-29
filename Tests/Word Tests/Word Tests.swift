#if Compiled
    import Byte
    import File_System
    import Form
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import HTTP_Router_Reply
    import IETF_RFC_8259
    import IETF_RFC_9110
    import JSON
    import Testing
    import Word

    @testable import OpenAPI_Interface

    @Suite struct `Word Tests` {}

    extension `Word Tests` {

        static let folder = #filePath.split(omittingEmptySubsequences: false, whereSeparator: { $0 == "/" || $0 == "\\" }).dropLast(2).joined(separator: "/")

        static func text(_ path: String) throws -> String? {
            try File(File.Path("\(folder)/\(path)")).read.existing().map { String(decoding: $0.map(\.underlying), as: UTF8.self) }
        }

        static func words(replying text: String) -> Word.Path {
            Word.Path(
                Word.API(sending: { (_: HTTP.Router.Request) async throws(Word.Failure) in
                    .init(
                        status: .ok,
                        headers: [HTTP.Field(name: .contentType, value: .init(unchecked: "application/json"))],
                        content: text.utf8.map(Byte.init(bitPattern:))
                    )
                })
            )
        }
    }

    extension `Word Tests` {

        static func read<Value: Form.Coded>(_: Value.Type, _ text: String) throws -> Value {
            var node = Form.Node.value(text)
            return try Value.fields.parse(&node)
        }

        static func written<Value: Form.Coded>(_ value: Value) throws -> Form.Node {
            var node = Form.Node.empty
            try Value.fields.serialize(value, into: &node)
            return node
        }
    }

    extension `Word Tests` {

        @Test
        func `the code compiled here is what the generator writes, indented under the condition`() throws {
            let description = try #require(try Self.text("Fixtures/Word/openapi.json"))
            let document = try OpenAPI.Document(try IETF.RFC.`8259`.Decode.parse(description.utf8.map { Byte($0) }))
            let output = try OpenAPI.Generator(document, profile: .init(namespace: "Word")).output()
            let modules = output.modules()
            #expect(OpenAPI.Generator.Coverage(output, sources: modules.flatMap { $0.files.map(\.element) }).isComplete)
            #expect(OpenAPI.Generator.Output.counted(modules).map(\.name) == ["Word Types", "Word"])
            for module in modules {
                for (name, text) in module.files {
                    let lines = text.split(separator: "\n", omittingEmptySubsequences: false).dropLast()
                    let indented = lines.map { $0.isEmpty ? "\n" : "    \($0)\n" }.joined()
                    let written = OpenAPI.Generator.Layout().text("#if Compiled\n" + indented + "#endif\n")
                    #expect(try Self.text("\(module.name)/Generated/Word.\(name).swift") == written, "\(module.name), \(name)")
                    #expect(written.split(separator: "\n").allSatisfy { $0.count <= 200 }, "\(module.name), \(name)")
                }
            }
        }

        @Test
        func `a type has the vendor's word, and Swift's own types stand beside it`() throws {
            let holder = Word.Holder(
                any: Word.`Any`(name: "a"),
                string: Word.String(name: "s", count: 1, flag: true, parent: .init(Word.String(name: "p"))),
                optional: Word.Optional(name: "o"),
                error: Word.Error(name: "e", additional: ["more": "text"]),
                array: Word.Array(name: "r"),
                json: Word.JSON(name: "j"),
                form: Word.Form(name: "f"),
                coder: Word.Coder(name: "c"),
                body: Word.Body(name: "b"),
                indirect: Word.Indirect(name: "i"),
                nested: Word.Nested(name: "n")
            )
            #expect(try Word.Holder.deserialize(Word.Holder.serialize(holder)) == holder)
            #expect(holder.error?.name == "e")
            #expect(Word.Holder(self: Word.SelfValue(name: "x"), type: Word.TypeValue(name: "y")).type?.name == "y")
        }

        @Test
        func `a property and a case have the vendor's word`() throws {
            var record = Word.Record(self: .self, init: .`init`, default: .default)
            record.`self` = .a
            #expect(try record.json == ["kind": "record", "self": "a", "init": "init", "default": "default"])
            #expect(try Word.Record(json: record.json) == record)

            let tag = Word.Tag.`self`("me")
            #expect(try tag.json == ["self": "me"])
            #expect(try Word.Tag(json: ["init": "x"]) == .`init`("x"))
            #expect(Word.Holder.WordValue(rawValue: "init") == .`init`)
            #expect(Word.Holder.WordValue(rawValue: "other") == .other)
            #expect(Word.Holder.WordValue(rawValue: "added") == .otherValue("added"))
        }

        @Test
        func `a call has the vendor's word, and a parameter named self is sent`() async throws {
            let words = Self.words(replying: #"{"name":"n"}"#)
            #expect(try await words.`self`("1").string(self: "a").name == "n")
            #expect(try await words.`self`("1").error(self: "a", error: .b).name == "n")
            let holder = try await Self.words(replying: #"{"word":"self"}"#).areas.`init`.get(self: "a", init: .`self`)
            #expect(holder.word == .`self`)

            let call = Word.API.Call.on(.`init`(self: "1", .init(self: "a", error: .a)))
            let sent = try Word.API.router.request(for: call)
            #expect(sent.target.reference == "/on/1/init")
            #expect(String(decoding: (sent.content ?? []).map(\.bitPattern), as: UTF8.self) == #"{"self":"a","error":"a"}"#)
        }

        @Test
        func `a union of plain values has its type in a path, a query and a header`() throws {
            let id = try Self.read(Word.PointIdForm.self, "6f1c0b1e-0b0a-4c1e-9d0e-0d5a3c1f2b3a")
            let call = Word.API.Call.points(.get(id: .integer(.max), .init(after: id, limit: .choice(.all)), .init(xSelf: .integer(7))))
            let sent = try Word.API.router.request(for: call)
            #expect(sent.target.reference == "/points/18446744073709551615?after=6f1c0b1e-0b0a-4c1e-9d0e-0d5a3c1f2b3a&limit=all")
            #expect(sent.headers[.init(unchecked: "X-Self")].map(\.text) == ["7"])
            guard case .text(let text) = id else {
                Issue.record("the text is not a UUID")
                return
            }
            #expect(text.value != nil)
        }

        @Test
        func `a value the vendor adds to a union of plain values stays readable`() throws {
            typealias Limit = Word.API.Points.Request.GetQuery.Limit
            #expect(try Self.read(Limit.self, "5") == .integer(5))
            #expect(try Self.read(Limit.self, "none") == .choice(.none))
            #expect(try Self.read(Limit.self, "some") == .other("some"))
            #expect(try Self.written(Limit.other("some")) == .value("some"))
            #expect(try Self.read(Word.FlowIdForm.self, "12") == .integer(12))
            #expect(try Self.read(Word.FlowIdForm.self, "ci.yml") == .text("ci.yml"))
        }

        @Test
        func `a refused status is written and read, and a failure of the connection has no reply`() throws {
            var reply = HTTP.Router.Response(status: .ok, content: [])
            try Word.Failure.refusal.serialize(.refused(.badGateway), into: &reply)
            #expect(reply.status == .badGateway)
            #expect(try Word.Failure.refusal.parse(&reply) == .refused(.badGateway))
            #expect(reply.content == nil)
            for failure in [Word.Failure.unreachable(HTTP.Router.Error.mismatch), .unreadable(.mismatch)] {
                #expect(throws: HTTP.Router.Error.unprintable) { try Word.Failure.refusal.serialize(failure, into: &reply) }
            }
            #expect(Word.Failure.unreachable(HTTP.Router.Error.mismatch) == .unreachable)
            #expect(Word.Failure.unreadable(.mismatch) == .unreadable)
            reply.status = .ok
            #expect(throws: HTTP.Router.Error.mismatch) { try Word.Failure.refusal.parse(&reply) }
        }
    }
#endif
