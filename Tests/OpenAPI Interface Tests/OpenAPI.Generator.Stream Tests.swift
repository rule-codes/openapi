import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Stream Tests` {}

extension `OpenAPI.Generator.Stream Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    static let schemas = """
        {"Part": {"type": "object", "properties": {"text": {"type": "string"}, "done": {"type": "boolean"}}},
         "Whole": {"type": "object", "properties": {"text": {"type": "string"}}}}
        """

    static func post(_ content: String, stream: String? = #"{"type": "boolean"}"#) -> String {
        let property = stream.map { #", "stream": \#($0)"# } ?? ""
        return #"""
            {"post": {"requestBody": {"content": {"application/json": {"schema": {"type": "object", "required": ["question", "stream"],
              "properties": {"question": {"type": "string"}\#(property)}}}}},
              "responses": {"200": {"description": "", "content": {\#(content)}}}}}
            """#
    }

    static func media(_ type: String, _ schema: String) -> String { #""\#(type)": {"schema": \#(schema)}"# }

    static let whole = media("application/json", ##"{"$ref": "#/components/schemas/Whole"}"##)

    static let part = ##"{"$ref": "#/components/schemas/Part"}"##

    static func output(
        _ paths: String,
        _ streams: OpenAPI.Map<OpenAPI.Generator.Profile.Stream> = [:]
    ) throws -> OpenAPI.Generator.Output {
        try Shop.output(paths: paths, schemas: schemas, profile: .init(namespace: "Shop", streams: streams))
    }

    static func text(_ output: OpenAPI.Generator.Output) -> String {
        (output.types.map(\.element) + output.contracts.map(\.element)).joined()
    }

    static func refusals(_ streams: OpenAPI.Map<OpenAPI.Generator.Profile.Stream>) -> [String] {
        let error = #expect(throws: OpenAPI.Generator.Error.self) { try output(#"{"/chat": \#(post(whole))}"#, streams) }
        guard case .profile(let refusals)? = error else { return [] }
        return refusals.map(\.description)
    }
}

extension `OpenAPI.Generator.Stream Tests` {

    @Test(arguments: [("text/event-stream", "events"), ("application/x-ndjson", "lines"), ("application/jsonl", "lines"), ("application/stream+json", "lines")])
    func `a reply the description also offers as a stream is a second call`(type: String, kind: String) throws {
        let output = try Self.output(#"{"/chat": \#(Self.post(Self.media(type, Self.part) + ", " + Self.whole))}"#)
        let text = Self.text(output)

        #expect(output.record.operations["POST /chat"] == "chat.create(_:)")
        #expect(output.record.operations["POST /chat (stream)"] == "chat.createStream(_:)")
        #expect(output.record.calls["POST /chat (stream)"] == "chat.createStream")
        #expect(text.contains("func createStream(_ request: Shop.API.Chat.Request.Create) async throws(Shop.Failure) -> HTTP.Stream<Shop.Part, Shop.Failure>"))
        #expect(text.contains("func create(_ request: Shop.API.Chat.Request.Create) async throws(Shop.Failure) -> Shop.Whole"))
        #expect(text.contains("extension Shop.API.Chat.CreateStream: HTTP.Streaming {"))
        #expect(text.contains("public static var stream: HTTP.Reply.Stream { .init(.\(kind)) }"))
        #expect(text.contains(#"(.accept, .init(unchecked: "\#(type)"))"#))
        #expect(text.contains("public struct Part:"))
        #expect(output.gaps.isEmpty)
    }

    @Test
    func `the switch is sent by each call and is no field of the request`() throws {
        let output = try Self.output(#"{"/chat": \#(Self.post(Self.media("text/event-stream", Self.part) + ", " + Self.whole))}"#)
        let text = Self.text(output)

        #expect(text.contains(#"HTTP.Body.json(Shop.API.Chat.Request.Create.self, marking: "stream", as: true)"#))
        #expect(text.contains(#"HTTP.Body.json(Shop.API.Chat.Request.Create.self, marking: "stream", as: false)"#))
        #expect(!text.contains("public var stream"))
        #expect(text.contains("public func create(question: String) async"))
        #expect(text.contains("public func createStream(question: String) async"))
    }

    @Test
    func `a profile states a stream that the description tells in prose`() throws {
        let value = try IETF.RFC.`8259`.Decode.parse(
            #"""
            {"namespace": "Shop", "streams": {"POST /chat": {"kind": "lines", "part": "Part", "end": {"done": true}, "switch": "stream"}}}
            """#.utf8.map { Byte($0) }
        )
        let output = try Shop.output(paths: #"{"/chat": \#(Self.post(Self.whole))}"#, schemas: Self.schemas, profile: .init(value))
        let text = Self.text(output)

        #expect(text.contains(#"HTTP.Reply.Stream { .init(.lines, end: .part("done", [true])) }"#))
        #expect(text.contains("HTTP.Stream<Shop.Part, Shop.Failure>"))
        #expect(text.contains("application/x-ndjson"))
    }

    @Test
    func `a profile states the word that ends a stream, and a switch with a word of its own`() throws {
        let content = Self.media("text/event-stream", Self.part) + ", " + Self.whole
        let output = try Self.output(
            #"{"/chat": \#(Self.post(content, stream: #"{"type": "string", "enum": ["sse", "audio"]}"#))}"#,
            ["POST /chat": .init(end: .word("[DONE]"), mark: .init("stream", value: "sse"))]
        )
        let text = Self.text(output)

        #expect(text.contains(#".init(.events, end: .word("[DONE]"))"#))
        #expect(text.contains(#"HTTP.Body.json(Shop.API.Chat.Request.Create.self, marking: "stream", as: "sse")"#))
        #expect(text.contains("HTTP.Body.json(Shop.API.Chat.Request.Create.self)\n"))
    }

    @Test
    func `a stream without a type is a gap, until the profile gives it one or leaves it out`() throws {
        let paths = #"{"/chat": \#(Self.post(Self.media("text/event-stream", #"{"type": "string"}"#) + ", " + Self.whole))}"#
        let untyped = try Self.output(paths)
        #expect(untyped.gaps.map(\.description) == ["stream without a type: POST /chat (text/event-stream)"])
        #expect(!Self.text(untyped).contains("HTTP.Stream<"))
        #expect(try Self.output(paths, ["POST /chat": .init(part: "Part")]).gaps.isEmpty)
        #expect(try Self.output(paths, ["POST /chat": .init(isOmitted: true)]).gaps.isEmpty)
    }

    @Test
    func `a reply that is only a stream is the call itself`() throws {
        let content = Self.media("text/event-stream", Self.part)
        let output = try Self.output(#"{"/alerts": {"get": {"responses": {"200": {"description": "", "content": {\#(content)}}}}}}"#)

        #expect(output.record.operations.map(\.element) == ["alerts.get()"])
        #expect(Self.text(output).contains("func get() async throws(Shop.Failure) -> HTTP.Stream<Shop.Part, Shop.Failure>"))
        #expect(OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element)).description.isEmpty)
    }

    @Test
    func `coverage lists a stream that the sources do not hold`() throws {
        let content = Self.media("text/event-stream", Self.part) + ", " + Self.whole
        let output = try Self.output(#"{"/chat": \#(Self.post(content))}"#)
        #expect(OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element)).description.isEmpty)
        #expect(OpenAPI.Generator.Coverage(output, sources: output.modules().flatMap { $0.files.map(\.element) }).isComplete)

        let older = try Self.output(#"{"/chat": \#(Self.post(Self.whole))}"#)
        let coverage = OpenAPI.Generator.Coverage(output, sources: older.contracts.map(\.element))
        #expect(coverage.missing == ["POST /chat (stream)"])
    }

    @Test
    func `a stated stream that cannot be written is refused`() {
        #expect(Self.refusals(["POST /chats": .init(kind: .lines, part: "Part")]) == ["streams POST /chats: nothing the generator writes has this entry"])
        #expect(Self.refusals(["POST /chat": .init(kind: .lines, part: "Nope")]) == ["streams POST /chat: nothing the generator writes has this entry"])
        #expect(
            Self.refusals(["POST /chat": .init(part: "Part")])
                == ["streams POST /chat: the description offers no typed stream here, so the profile states its kind and its part"]
        )
        #expect(
            Self.refusals(["POST /chat": .init(kind: .lines, part: "Part", mark: .init("flow"))])
                == ["streams POST /chat: nothing the generator writes has this entry"]
        )
    }

    @Test
    func `a profile names the streamed call`() throws {
        let paths = #"{"/chat": \#(Self.post(Self.media("text/event-stream", Self.part) + ", " + Self.whole))}"#
        let key = "POST /chat (stream)"
        let output = try Shop.output(paths: paths, schemas: Self.schemas, profile: .init(namespace: "Shop", operations: [key: "follow"]))
        #expect(output.record.operations[key] == "chat.follow(_:)")
        #expect(output.record.calls[key] == "chat.follow")
        #expect(throws: OpenAPI.Generator.Error.self) {
            try Shop.output(paths: paths, schemas: Self.schemas, profile: .init(namespace: "Shop", operations: [key: "not a name"]))
        }
    }

    @Test
    func `an operation without a stream is written as before`() throws {
        let output = try Self.output(#"{"/chat": \#(Self.post(Self.whole))}"#)
        #expect(Self.text(output).contains("public func create(question: String, stream: Bool)"))
        #expect(output.record.operations.count == 1)
    }

    @Test
    func `the messages of an event stream state where a payload and a header stand`() throws {
        let event = { (name: String, properties: String) in
            #"{"type": "object", "required": ["\#(name)"], "additionalProperties": false, "properties": {"\#(name)": {"type": "object", "properties": {\#(properties)}}}}"#
        }
        let events = [
            event("plain", #""a": {"type": "string"}"#),
            event("raw", #""body": {"type": "string", "format": "byte", "x-event": "payload"}, "size": {"type": "integer", "x-event": "header"}"#),
            event("note", #""text": {"type": "string", "x-event": "payload"}"#),
            event("held", ##""whole": {"$ref": "#/components/schemas/Whole", "x-event": "payload", "xml": {"name": "Whole"}}"##),
        ]
        let schema = #"{"oneOf": [\#(events.joined(separator: ", "))]}"#
        let paths = { (extra: String) in
            #"{"/tail": {"get": {"responses": {"200": {"description": "", "content": {"application/vnd.amazon.eventstream": {"schema": \#(schema)\#(extra)}}}}}}}"#
        }
        let output = try Self.output(paths(""), ["GET /tail": .init(end: .part("event", ["note"]))])
        let layouts = #""raw": .init(payload: .bytes("body"), headers: ["size"]), "note": .init(payload: .text("text"))"#
        #expect(Self.text(output).contains(#".init(.messages([\#(layouts), "held": .init(payload: .value("whole"))]), end: .part("event", ["note"]))"#))
        #expect(!Self.text(output).contains("static var parts"))
        #expect(OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element)).description.isEmpty)

        let markup = Self.text(try Self.output(paths(#", "x-parts": "application/xml""#)))
        #expect(markup.contains(#"[\#(layouts), "held": .init(payload: .value("Whole"))]"#))
        #expect(markup.contains("public static var parts: HTTP.Reply.Stream.Parts<Part> { .markup(Part.markup) }"))
        #expect(!markup.contains("import JSON\n"))
        let ended = Self.text(try Self.output(paths(#", "x-parts": "application/xml""#), ["GET /tail": .init(end: .part("event", ["note"]))]))
        #expect(ended.contains("\nimport JSON\n"))
    }

    @Test
    func `the headers and the status of a reply that is only a stream are given beside it`() throws {
        let paths = { (headers: String, more: String) in
            let reply = { (type: String) in #"{"description": "", "headers": {\#(headers)}, "content": {\#(Self.media(type, Self.part))}}"# }
            let type = "application/vnd.amazon.eventstream"
            return #"{"/tail": {"get": {"responses": {"200": \#(reply(type))\#(more.isEmpty ? "" : #", "\#(more)": \#(reply(type))"#)}}}}"#
        }
        let header = { (name: String) in #""\#(name)": {"schema": {"type": "string"}}"# }
        let output = try Self.output(paths(header("X-Shard") + ", " + header("Content-Type"), "2XX"))
        let text = Self.text(output)
        let stream = "HTTP.Stream<Shop.Part, Shop.Failure>"
        #expect(text.contains("func get() async throws(Shop.Failure) -> HTTP.Reply.Message<Shop.API.Tail.Reply.GetHeaders, \(stream)>"))
        #expect(text.contains("public func get() async throws(Shop.Failure) -> \(stream) { try await self.contract.tail.get().body }"))
        #expect(text.contains("public func getReply() async throws(Shop.Failure) -> HTTP.Reply.Message<Shop.API.Tail.Reply.GetHeaders, \(stream)>"))
        #expect(text.contains("extension Shop.API.Tail.Get: HTTP.Headed {"))
        #expect(text.contains("HTTP.Header.reply(Shop.API.Tail.Reply.GetHeaders.self)"))
        #expect(text.contains("public var xShard: String?") && text.contains("public var contentType: String?"))
        #expect(OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element)).description.isEmpty)
        let bare = try Self.output(paths("", ""))
        #expect(OpenAPI.Generator.Coverage(output, sources: bare.contracts.map(\.element)).replies == ["GET /tail X-Shard", "GET /tail Content-Type"])

        let told = Self.text(try Self.output(paths("", "2XX")))
        #expect(told.contains("public static var headers: HTTP.Reply.Nothing { HTTP.Reply.Nothing() }"))
        #expect(told.contains("HTTP.Reply.Message<HTTP.Reply.Nothing, \(stream)>"))
        #expect(!Self.text(bare).contains("HTTP.Reply.Message<"))
    }

    @Test
    func `a stream offered beside a whole reply keeps its call, for the whole reply has the headers`() throws {
        let content = Self.media("text/event-stream", Self.part) + ", " + Self.whole
        let paths = #"{"/chat": {"get": {"responses": {"200": {"description": "", "headers": {"X-Shard": {}}, "content": {\#(content)}}}}}}"#
        let text = Self.text(try Self.output(paths))
        #expect(text.contains("func getStream() async throws(Shop.Failure) -> HTTP.Stream<Shop.Part, Shop.Failure>"))
        #expect(text.contains("public func getReply()") && !text.contains("getStreamReply"))
    }
}

extension `OpenAPI.Generator.Stream Tests` {

    static func addressed(_ extra: String = "", path: String = "/replay") -> String {
        #"""
        {"\#(path)": {"get": {"x-address": "url"\#(extra),
          "responses": {"200": {"description": "", "content": {\#(media("text/event-stream", part))}}}}}}
        """#
    }

    @Test
    func `an operation whose address is an argument takes it and sends it nowhere else`() throws {
        let output = try Self.output(Self.addressed(), ["GET /replay": .init(kind: .text, end: .part("event", [.string("done")]))])
        let text = Self.text(output)

        #expect(output.record.operations["GET /replay"] == "replay.get(url:)")
        #expect(text.contains("func get(url: IETF.RFC.`3986`.URI) async throws(Shop.Failure) -> HTTP.Stream<Shop.Part, Shop.Failure>"))
        #expect(text.contains("HTTP.Target.Address()"))
        #expect(text.contains("public static var isAddressed: Bool { true }"))
        #expect(text.contains(#"HTTP.Reply.Stream { .init(.text, end: .part("event", ["done"])) }"#))
        #expect(!text.contains("\"replay\""))
        #expect(OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element)).isComplete)
        #expect(OpenAPI.Generator.Coverage(output, sources: []).missing == ["GET /replay"])
    }

    @Test(arguments: [
        (#", "parameters": [{"name": "since", "in": "query", "schema": {"type": "string"}}]"#, "/replay"),
        (#", "parameters": [{"name": "id", "in": "path", "required": true, "schema": {"type": "string"}}]"#, "/replay/{id}"),
    ])
    func `an operation whose address is an argument takes no path or query parameter`(extra: String, path: String) throws {
        let error = #expect(throws: OpenAPI.Generator.Error.self) { try Self.output(Self.addressed(extra, path: path)) }
        guard case .profile(let refusals)? = error else { return }
        #expect(refusals.map(\.reason) == [.addressed])
    }
}

extension `OpenAPI.Generator.Stream Tests` {

    @Test
    func `a stream takes the name the profile states, beside a call at the same address`() throws {
        let body = #"{"content": {"application/json": {"schema": {"type": "object", "properties": {"question": {"type": "string"}}}}}}"#
        let post = #"{"requestBody": \#(body), "responses": {}}"#
        let streamed = Self.post(Self.media("text/event-stream", Self.part) + ", " + Self.whole)
        let put = streamed.replacing(#"{"post":"#, with: #""put":"#)
        let path = #"{"post": \#(post), \#(put)"#
        let profile = OpenAPI.Generator.Profile(namespace: "Shop", operations: ["PUT /chat (stream)": "follow"])
        let output = try Shop.output(paths: #"{"/chat": \#(path)}"#, schemas: Self.schemas, profile: profile)

        #expect(output.record.operations["PUT /chat (stream)"] == "chat.follow(_:)")
    }

    @Test
    func `a profile reads a stream that ends on one of several values, switched by a stated value`() throws {
        let value = try IETF.RFC.`8259`.Decode.parse(
            #"""
            {"namespace": "Shop", "streams": {"POST /chat":
              {"kind": "lines", "part": "Part", "end": {"done": [true, "yes"]}, "switch": {"format": "sse"}}}}
            """#.utf8.map { Byte($0) }
        )
        let stream = try #require(try OpenAPI.Generator.Profile(value).streams["POST /chat"])

        #expect(stream.end == .part("done", [true, "yes"]))
        #expect(stream.mark == .init("format", value: "sse"))
    }
}

extension `OpenAPI.Generator.Stream Tests` {

    @Test(arguments: [("audio/mpeg", #".init(.bytes(type: "audio", subtype: "mpeg"))"#), ("audio/*", #".init(.bytes(type: "audio", subtype: "*"))"#)])
    func `a reply of bytes that a profile calls a stream gives the bytes as they arrive`(type: String, stream: String) throws {
        let audio = Self.media(type, #"{"type": "string", "format": "binary"}"#)
        let output = try Self.output(#"{"/speech": \#(Self.post(audio, stream: nil))}"#, ["POST /speech": .init(kind: .bytes)])
        let text = Self.text(output)

        #expect(output.record.operations["POST /speech (stream)"] == nil)
        #expect(text.contains("HTTP.Stream<[Byte], Shop.Failure>"))
        #expect(text.contains("public static var stream: HTTP.Reply.Stream { \(stream) }"))
        #expect(text.contains("public static var parts: HTTP.Reply.Stream.Parts<Part> { .bytes }"))
        #expect(text.contains("public typealias Part = [Byte]"))
        #expect(output.gaps.isEmpty)
    }

    @Test
    func `bytes are no stream of a reply that is JSON`() {
        #expect(Self.refusals(["POST /chat": .init(kind: .bytes)]).count == 1)
    }
}
