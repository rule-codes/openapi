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
