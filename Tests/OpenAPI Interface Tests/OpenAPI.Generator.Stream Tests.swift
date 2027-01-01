import Testing

@testable import OpenAPI_Interface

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
        #expect(text.contains("func createStream(_ request: Shop.API.Chat.Request.Create) async throws(Shop.Failure) -> Async.Sequence.Witness<Shop.Part, Shop.Failure>"))
        #expect(text.contains("func create(_ request: Shop.API.Chat.Request.Create) async throws(Shop.Failure) -> Shop.Whole"))
        #expect(text.contains("extension Shop.API.Chat.CreateStream: HTTP.Streaming {"))
        #expect(text.contains("public static var stream: HTTP.Reply.Stream { .init(.\(kind)) }"))
        #expect(text.contains(#"(.accept, .init(unchecked: "\#(type)"))"#))
        #expect(text.contains("public struct Part:"))
        #expect(output.gaps.isEmpty)
    }

    @Test(arguments: ["application/json;stream=watch", "application/json; stream=watch"])
    func `JSON with the parameter of a watch is a stream of lines that is asked for as JSON`(type: String) throws {
        let output = try Self.output(#"{"/chat": \#(Self.post(Self.whole + ", " + Self.media(type, Self.part)))}"#)
        let text = Self.text(output)

        #expect(text.contains("func createStream(_ request: Shop.API.Chat.Request.Create) async throws(Shop.Failure) -> Async.Sequence.Witness<Shop.Part, Shop.Failure>"))
        #expect(text.contains("func create(_ request: Shop.API.Chat.Request.Create) async throws(Shop.Failure) -> Shop.Whole"))
        #expect(text.contains("public static var stream: HTTP.Reply.Stream { .init(.lines) }"))
        #expect(text.contains(#"(.accept, .init(unchecked: "application/json"))"#))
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
        #expect(text.contains("Async.Sequence.Witness<Shop.Part, Shop.Failure>"))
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
        #expect(!Self.text(untyped).contains("Async.Sequence.Witness<"))
        #expect(try Self.output(paths, ["POST /chat": .init(part: "Part")]).gaps.isEmpty)
        #expect(try Self.output(paths, ["POST /chat": .init(isOmitted: true)]).gaps.isEmpty)
    }

    @Test
    func `a reply that is only a stream is the call itself`() throws {
        let content = Self.media("text/event-stream", Self.part)
        let output = try Self.output(#"{"/alerts": {"get": {"responses": {"200": {"description": "", "content": {\#(content)}}}}}}"#)

        #expect(output.record.operations.map(\.element) == ["alerts.get()"])
        #expect(Self.text(output).contains("func get() async throws(Shop.Failure) -> Async.Sequence.Witness<Shop.Part, Shop.Failure>"))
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
        let stream = "Async.Sequence.Witness<Shop.Part, Shop.Failure>"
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
        #expect(text.contains("func getStream() async throws(Shop.Failure) -> Async.Sequence.Witness<Shop.Part, Shop.Failure>"))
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
        #expect(text.contains("func get(url: IETF.RFC.`3986`.URI) async throws(Shop.Failure) -> Async.Sequence.Witness<Shop.Part, Shop.Failure>"))
        #expect(text.contains("HTTP.Target.Address()"))
        #expect(text.contains("public static var isAddressed: Bool { true }"))
        #expect(text.contains(#"HTTP.Reply.Stream { .init(.text, end: .part("event", ["done"])) }"#))
        #expect(!text.contains("\"replay\""))
        #expect(OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element)).isComplete)
        #expect(OpenAPI.Generator.Coverage(output, sources: []).missing == ["GET /replay"])
    }

    @Test
    func `a body with a field named as the address of its operation stays one value`() throws {
        let body = { (field: String) in
            #", "requestBody": {"content": {"application/json": {"schema": {"type": "object", "properties": {"\#(field)": {"type": "string"}}}}}}"#
        }
        let shared = Self.text(try Self.output(Self.addressed(body("url"))))
        let own = Self.text(try Self.output(Self.addressed(body("note"))))

        #expect(shared.contains("public func get(url: IETF.RFC.`3986`.URI, _ request: Shop.API.Replay.Request.Get) async throws(Shop.Failure)"))
        #expect(own.contains("public func get(url: IETF.RFC.`3986`.URI, note: String? = nil) async throws(Shop.Failure)"))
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
        #expect(text.contains("Async.Sequence.Witness<[Byte], Shop.Failure>"))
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

extension `OpenAPI.Generator.Stream Tests` {

    static let both = #""responses": {"200": {"description": "", "content": {\#(media("text/event-stream", part)), \#(whole)}}}"#

    static func asked(_ schema: String) -> String {
        #"{"/chat": {"get": {"parameters": [{"name": "stream", "in": "query", "schema": \#(schema)}, {"name": "size", "in": "query", "schema": {"type": "string"}}], \#(both)}}}"#
    }

    static func sent(_ type: String, _ schema: String, _ more: String = "") -> String {
        #"{"/chat": {"post": {"requestBody": {"content": {"\#(type)": {"schema": \#(schema)}\#(more)}}, \#(both)}}}"#
    }

    static func question(_ stream: String) -> String {
        #"{"type": "object", "properties": {"question": {"type": "string"}, "stream": \#(stream)}}"#
    }

    @Test(arguments: [
        (#"{"type": "boolean"}"#, nil, "true"),
        (#"{"type": "boolean", "default": false}"#, nil, "true"),
        (#"{"type": "boolean", "default": true}"#, "false", "true"),
    ])
    func `a switch in the query is sent by the streamed call, and by the other only where it is on by itself`(schema: String, whole: String?, streamed: String) throws {
        let output = try Self.output(Self.asked(schema))
        let pairs = Self.text(output).split(separator: "\n").filter { $0.contains("HTTP.Query.Pair(") }

        #expect(pairs == [whole, streamed].compactMap(\.self).map { #"        HTTP.Query.Pair("stream", "\#($0)")"# })
        #expect(output.streamed["GET /chat"] == "?stream=\(streamed)")
        #expect(output.fixed["GET /chat"] == whole.map { "?stream=\($0)" })
        #expect(!Self.text(output).contains("public var stream"))
        #expect(Self.text(output).contains("public var size: String?\n"))
    }

    @Test
    func `a switch in the query takes the word the profile states`() throws {
        let output = try Self.output(Self.asked(#"{"type": "string"}"#), ["GET /chat": .init(mark: .init("stream", value: "yes"))])

        #expect(Self.text(output).ranges(of: #"HTTP.Query.Pair("stream", "yes")"#).count == 1)
        #expect(output.fixed["GET /chat"] == nil)
    }

    @Test
    func `a parameter named stream that is no flag stays a parameter`() throws {
        let text = Self.text(try Self.output(Self.asked(#"{"type": "string"}"#)))

        #expect(!text.contains("HTTP.Query.Pair("))
        #expect(text.contains("public var stream: String?\n"))
    }

    @Test(arguments: [
        (
            "application/x-www-form-urlencoded", #"HTTP.Body.form(Shop.API.Chat.Request.Create.self, marks: ["stream": "true"])"#,
            #"HTTP.Body.form(Shop.API.Chat.Request.Create.self, marks: ["stream": "false"])"#
        ),
        (
            "multipart/form-data", #"HTTP.Body.multipart(Shop.API.Chat.Request.Create.self, marking: "stream", as: "true")"#,
            #"HTTP.Body.multipart(Shop.API.Chat.Request.Create.self, marking: "stream", as: "false")"#
        ),
    ])
    func `a switch in a form is sent with the form and is no field of it`(type: String, streamed: String, whole: String) throws {
        let output = try Self.output(Self.sent(type, Self.question(#"{"type": "boolean"}"#)))
        let text = Self.text(output)

        let lines = text.split(separator: "\n").filter { $0.hasPrefix("        HTTP.Body.") || $0.contains(": HTTP.Operation {") || $0.contains(": HTTP.Streaming {") }
        let calls = ["extension Shop.API.Chat.Create: HTTP.Operation {", "extension Shop.API.Chat.CreateStream: HTTP.Streaming {"]

        #expect(lines.map(String.init) == [calls[0], "        \(whole)", calls[1], "        \(streamed)"])
        #expect(!text.contains("public var stream"))
        #expect(text.contains("public var question: String?\n"))
        #expect(output.gaps.isEmpty)
    }

    @Test
    func `a switch in a form takes the word the profile states, and the other call leaves it out`() throws {
        let paths = Self.sent("application/x-www-form-urlencoded", Self.question(#"{"type": "string"}"#))
        let text = Self.text(try Self.output(paths, ["POST /chat": .init(mark: .init("stream", value: "yes"))]))

        #expect(text.contains(#"        HTTP.Body.form(Shop.API.Chat.Request.Create.self, marks: ["stream": "yes"])"# + "\n"))
        #expect(text.contains("        HTTP.Body.form(Shop.API.Chat.Request.Create.self)\n"))
    }

    @Test
    func `lines of JSON have no place for a switch, so each line keeps it`() throws {
        let text = Self.text(try Self.output(Self.sent("application/x-ndjson", #"{"type": "array", "items": \#(Self.question(#"{"type": "boolean"}"#))}"#)))

        #expect(text.ranges(of: "        HTTP.Body.lines(Shop.API.Chat.Request.CreateBody.self)\n").count == 2)
        #expect(text.contains("public var stream: Bool?\n"))
    }

    @Test
    func `a body sent as any of its formats holds no switch, and both calls take it as it is`() throws {
        let paths = Self.sent("application/json", Self.question(#"{"type": "boolean"}"#), #", "application/octet-stream": {}, "text/plain": {}"#)
        let output = try Self.output(paths)
        let text = Self.text(output)

        #expect(output.record.operations["POST /chat"] == "chat.create(_:)")
        #expect(output.record.operations["POST /chat (stream)"] == "chat.createStream(_:)")
        #expect(text.ranges(of: "(_ request: HTTP.Body.Media) async").count >= 2)
        #expect(text.ranges(of: "        HTTP.Body.Media.Coder()\n").count == 2)
    }

    @Test
    func `a second format that cannot hold the switch has no streamed call`() throws {
        let output = try Self.output(Self.sent("application/json", Self.question(#"{"type": "boolean"}"#), #", "text/csv": {}"#))

        #expect(output.record.operations.map(\.name) == ["POST /chat", "POST /chat (stream)", "POST /chat#Content-Type=text/csv"])
    }

    @Test
    func `the stream of a call that is a function is named stream`() throws {
        let output = try Self.output(#"{"/chat/{id}/run": {"post": {\#(Self.both)}}, "/chat/{id}/run/note": {"get": {"responses": {}}}}"#)

        #expect(output.record.operations["POST /chat/{id}/run (stream)"] == "chat.run.stream(id:)")
    }

    @Test
    func `a stream whose parts are events with a name and data is read as such`() throws {
        let event = #"{"type": "object", "required": ["event", "data"], "properties": {"event": {"type": "string"}, "data": {"type": "string"}}}"#
        let paths = #"{"/tail": {"get": {"responses": {"200": {"description": "", "content": {\#(Self.media("text/event-stream", event))}}}}}}"#

        #expect(Self.text(try Self.output(paths)).contains("HTTP.Reply.Stream { .init(.named) }"))
        #expect(Self.text(try Self.output(paths, ["GET /tail": .init(kind: .events)])).contains("HTTP.Reply.Stream { .init(.events) }"))
    }

    @Test
    func `a stream of numbers needs the module that reads them as JSON`() throws {
        let output = try Self.output(#"{"/n": {"get": {"responses": {"200": {"description": "", "content": {\#(Self.media("application/x-ndjson", #"{"type": "integer"}"#))}}}}}}"#)

        #expect(try #require(output.contracts["API.N"]).contains("-> Async.Sequence.Witness<Int64, Shop.Failure>"))
        #expect(output.coding == ["API.N"])
    }

    @Test
    func `a stream of bytes states no part, no end, and only a switch the call has`() {
        let unknown = ["streams POST /chat: nothing the generator writes has this entry"]
        let paths = Self.sent("application/json", Self.question(#"{"type": "string"}"#)).replacing("application/json\": {\"schema\": {\"$ref", with: "audio/mpeg\": {\"schema\": {\"$ref")
        let refused = { (stream: OpenAPI.Generator.Profile.Stream) -> [String] in
            let error = #expect(throws: OpenAPI.Generator.Error.self) { try Self.output(paths, ["POST /chat": stream]) }
            guard case .profile(let refusals)? = error else { return [] }
            return refusals.map(\.description)
        }

        #expect(refused(.init(kind: .bytes, part: "Part")) == unknown)
        #expect(refused(.init(kind: .bytes, end: .word("end"))) == unknown)
        #expect(refused(.init(kind: .bytes, mark: .init("flow"))) == unknown)
        #expect(
            Self.refusals(["POST /chat": .init(kind: .bytes)])
                == ["streams POST /chat: the description offers no typed stream here, so the profile states its kind and its part"]
        )
    }

    @Test
    func `a kind of stream without a part is refused where the description offers no stream`() {
        #expect(
            Self.refusals(["POST /chat": .init(kind: .lines)])
                == ["streams POST /chat: the description offers no typed stream here, so the profile states its kind and its part"]
        )
    }

    @Test(arguments: [
        (["GET /chat (stream)": "createStream"], "GET /chat (stream): the name is already used at its place, by the path word createStream"),
        (["GET /chat (stream)": "Not One"], "GET /chat (stream): the name is not a Swift name in the generator's form"),
        (["GET /chat": "follow", "POST /chat (stream)": "follow"], "POST /chat (stream): the name is already used at its place, by GET /chat"),
        (["GET /chat (stream)": "model"], "GET /chat (stream): the name is already used at its place"),
    ])
    func `a name of a streamed call that cannot stand at its place is refused`(operations: [String: String], reason: String) {
        let paths = #"{"/chat": {"get": {\#(Self.both)}, "post": {\#(Self.both)}}, "/chat/createStream": {"get": {"responses": {}}}}"#
        var given: OpenAPI.Map<String> = [:]
        for (key, name) in operations { given[key] = name }
        let error = #expect(throws: OpenAPI.Generator.Error.self) {
            try Shop.output(paths: paths, schemas: Self.schemas, profile: .init(namespace: "Shop", operations: given))
        }
        guard case .profile(let refusals)? = error else { return }

        #expect(refusals.map(\.description) == ["operations \(reason)"])
    }

    @Test
    func `a streamed call without a given name yields to one that has it`() throws {
        let output = try Shop.output(
            paths: #"{"/chat": {"get": {\#(Self.both)}, "post": {\#(Self.both)}}}"#,
            schemas: Self.schemas,
            profile: .init(namespace: "Shop", operations: ["GET /chat": "updateStream", "POST /chat": "update"])
        )

        #expect(output.record.operations["GET /chat"] == "chat.updateStream()")
        #expect(output.record.operations["POST /chat (stream)"] == "chat.updateStreamValue()")
    }

    @Test
    func `a property of a message whose schema is only true stays in its value`() throws {
        let event =
            #"{"type": "object", "required": ["a"], "additionalProperties": false, "properties": {"a": {"type": "object", "properties": {"x": true, "y": {"type": "string", "x-event": "header"}}}}}"#
        let content = Self.media("application/vnd.amazon.eventstream", #"{"oneOf": [\#(event)]}"#)
        let text = Self.text(try Self.output(#"{"/tail": {"get": {"responses": {"200": {"description": "", "content": {\#(content)}}}}}}"#))

        #expect(text.contains(#"HTTP.Reply.Stream { .init(.messages(["a": .init(headers: ["y"])])) }"#))
    }

    @Test
    func `a call that is only a stream keeps the path of its server and its fixed query`() throws {
        let content = Self.media("text/event-stream", Self.part)
        let server = #""servers": [{"url": "https://shop.example/v1"}]"#
        let fixed = #""parameters": [{"name": "kind", "in": "query", "required": true, "schema": {"type": "string", "const": "all"}}]"#
        let output = try Self.output(#"{"/tail": {"get": {\#(server), \#(fixed), "responses": {"200": {"description": "", "content": {\#(content)}}}}}}"#)

        #expect(output.alone == ["GET /tail"])
        #expect(output.bases["GET /tail"] == "/v1")
        #expect(output.fixed["GET /tail"] == "?kind=all")
    }

    @Test
    func `a header of a message may have a name that XML has not, unless its value is XML`() throws {
        let event =
            #"{"type": "object", "required": ["note"], "additionalProperties": false, "properties": {"note": {"type": "object", "properties": {"a b": {"type": "string", "x-event": "header"}}}}}"#
        let paths = { (extra: String) in
            #"{"/tail": {"get": {"responses": {"200": {"description": "", "content": {"application/vnd.amazon.eventstream": {"schema": {"oneOf": [\#(event)]}\#(extra)}}}}}}}"#
        }

        #expect(Self.text(try Self.output(paths(""))).contains(#".messages(["note": .init(headers: ["a b"])])"#))
        #expect(throws: OpenAPI.Generator.Error.description(.unexpected(.string("a b"), at: JSON_Schema.Location(["xml", "name"])))) {
            try Self.output(paths(#", "x-parts": "application/xml""#))
        }
    }
}
