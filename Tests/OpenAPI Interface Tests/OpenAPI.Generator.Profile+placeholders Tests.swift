import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Profile+placeholders Tests` {}

extension `OpenAPI.Generator.Profile+placeholders Tests` {

    static func value(_ text: String) -> IETF.RFC.`8259`.Value? {
        do {
            return try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) })
        } catch {
            return nil
        }
    }

    static func replaced(_ text: String, at places: String...) throws(OpenAPI.Generator.Error) -> String {
        try OpenAPI.Generator.Profile(namespace: "Shop", placeholders: places).placeholding(text) { Self.value($0) }
    }

    static let described = #"""
        {"openapi": "3.0.3", "info": {"title": "Shop", "version": "1"},
         "paths": {"/orders": {"get": {"responses": {"default": {"description": "any"},
           "200": {"description": "ok", "content": {"application/json": {
             "schema": {"type": "object", "properties": {"region":
               {"type": "string", "enum": ["north\u002done"], "default": "north-one"}}}, "example": "printed\/key"}}}}}}}}
        """#

    static let example = "/paths/~1orders/get/responses/200/content/application~1json/example"

    @Test
    func `the text of a named example is replaced, and nothing else in the file`() throws {
        let replaced = try Self.replaced(Self.described, at: Self.example)
        #expect(replaced == Self.described.replacing("printed\\/key", with: "placeholder"))
        #expect(try Self.replaced(replaced, at: Self.example) == replaced)
    }

    @Test(arguments: [
        ("/paths/~1orders/get/responses/200/content/application~1json/schema/properties/region/default", "depended"),
        ("/info/title", "unexampled"),
        ("/paths/~1orders/get/responses/default/description", "unexampled"),
        ("/paths/~1orders/get/responses/200/content/application~1json/schema/default", "missing"),
    ])
    func `a place that cannot hold the placeholder is refused by name`(place: String, reason: String) {
        let error = #expect(throws: OpenAPI.Generator.Error.self) { try Self.replaced(Self.described, at: place) }
        guard case .profile(let refusals)? = error else {
            Issue.record("the place was not refused")
            return
        }
        #expect(refusals.map(\.entry) == [place])
        #expect(refusals.map { String(describing: $0.reason) } == [reason])
    }

    @Test
    func `a replaced text that stands at a second place refuses that place`() {
        let text = Self.described.replacing(#""description": "ok""#, with: #""description": "printed/key""#)
        let error = #expect(throws: OpenAPI.Generator.Error.self) { try Self.replaced(text, at: Self.example) }
        guard case .profile(let refusals)? = error else {
            Issue.record("the place was not refused")
            return
        }
        #expect(refusals.map(\.entry) == ["/paths/~1orders/get/responses/200/description"])
    }
}

extension `OpenAPI.Generator.Profile+placeholders Tests` {

    @Test
    func `a replaced text that also stands in a list refuses its place there`() {
        let text = Self.described.replacing(#""enum": ["north\u002done"]"#, with: #""enum": ["printed/key"]"#)
        let error = #expect(throws: OpenAPI.Generator.Error.self) { try Self.replaced(text, at: Self.example) }
        guard case .profile(let refusals)? = error else {
            Issue.record("the place was not refused")
            return
        }
        #expect(refusals.map(\.entry).contains { $0.hasSuffix("/enum/0") })
    }
}

extension `OpenAPI.Generator.Profile+placeholders Tests` {

    static func refusals(_ body: () throws(OpenAPI.Generator.Error) -> String) -> [String] {
        do throws(OpenAPI.Generator.Error) {
            _ = try body()
            return []
        } catch {
            guard case .profile(let refusals) = error else { return ["\(error)"] }
            return refusals.map { "\($0.entry) \($0.reason)" }
        }
    }

    static func document(_ content: String...) -> String {
        let replies = content.enumerated().map { index, content in
            #""/\#(index)a": {"get": {"responses": {"200": {"description": "", "content": {"application/json": \#(content)}}}}}"#
        }
        return #"{"openapi": "3.0.3", "info": {"title": "Shop", "version": "1"}, "paths": {\#(replies.joined(separator: ", "))}}"#
    }

    static func place(_ index: Int, _ rest: String) -> String { "/paths/~1\(index)a/get/responses/200/content/application~1json/\(rest)" }

    @Test
    func `a text without named places is left alone, and one that cannot be read is refused`() throws {
        #expect(try Self.replaced("no JSON") == "no JSON")
        #expect(Self.refusals { () throws(OpenAPI.Generator.Error) in try Self.replaced("no JSON", at: Self.example) } == ["\(Self.example) unwritten"])

        let profile = OpenAPI.Generator.Profile(namespace: "Shop", placeholders: [Self.example])
        let refused = Self.refusals { () throws(OpenAPI.Generator.Error) in
            try profile.placeholding(Self.described) { $0.contains("\"placeholder\"") ? nil : Self.value($0) }
        }
        #expect(refused == ["\(Self.example) unwritten"])
    }

    @Test
    func `a text that the file writes in another way is refused, since nothing there can be replaced`() {
        let text = Self.described.replacing(#"printed\/key"#, with: #"printed\u002fkey"#)

        #expect(Self.refusals { () throws(OpenAPI.Generator.Error) in try Self.replaced(text, at: Self.example) } == ["\(Self.example) unwritten"])
    }

    @Test
    func `an example in a list is replaced at its place alone`() throws {
        let text = Self.document(#"{"example": ["first", {"key": "second"}, "third"]}"#)
        let expected = text.replacing("second", with: "placeholder")

        #expect(try Self.replaced(text, at: Self.place(0, "example/1/key")) == expected)
        #expect(Self.refusals { () throws(OpenAPI.Generator.Error) in try Self.replaced(text, at: Self.place(0, "example/3")) } == [Self.place(0, "example/3") + " missing"])
        #expect(Self.refusals { () throws(OpenAPI.Generator.Error) in try Self.replaced(text, at: Self.place(0, "example/0/a")) } == [Self.place(0, "example/0/a") + " missing"])
    }

    @Test
    func `two texts that only together change the generated code are both refused`() {
        let shape = { (word: String) in #"{"schema": {"type": "object", "properties": {"a": {"type": "string", "default": "\#(word)"}}}}"# }
        let places = [Self.place(0, "schema/properties/a/default"), Self.place(1, "schema/properties/a/default")]
        let profile = OpenAPI.Generator.Profile(namespace: "Shop", placeholders: places, shared: true)
        let refused = Self.refusals { () throws(OpenAPI.Generator.Error) in
            try profile.placeholding(Self.document(shape("one"), shape("two"))) { Self.value($0) }
        }

        #expect(refused == places.map { "\($0) depended" })
    }

    @Test
    func `a text that an entry of the profile rests on is refused`() throws {
        let place = Self.place(0, "example/type")
        let profile = OpenAPI.Generator.Profile(
            namespace: "Shop",
            integers: [try #require(JSON_Schema.Location(Self.place(0, "example")))],
            placeholders: [place]
        )
        let refused = Self.refusals { () throws(OpenAPI.Generator.Error) in
            try profile.placeholding(Self.document(#"{"example": {"type": "number"}}"#)) { Self.value($0) }
        }

        #expect(refused == ["\(place) depended"])
    }

    @Test
    func `a description the generator cannot read is refused as such`() {
        #expect(throws: OpenAPI.Generator.Error.description(.missing("info", at: JSON_Schema.Location()))) {
            try Self.replaced(#"{"openapi": "3.0.3", "paths": {}, "example": "key"}"#, at: "/example")
        }
    }
}
