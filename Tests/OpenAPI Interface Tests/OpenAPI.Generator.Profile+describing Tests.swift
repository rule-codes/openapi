import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Profile+describing Tests` {}

extension `OpenAPI.Generator.Profile+describing Tests` {

    typealias Read = `OpenAPI.Generator.Profile Tests`

    static func schemas(_ schemas: String, _ profile: String = "") throws -> IETF.RFC.`8259`.Value? {
        try Read.profile(#"{"namespace": "Shop"\#(profile)}"#).description(try Read.value(#"{"components": {"schemas": \#(schemas)}}"#))["components"]?["schemas"]
    }
}

extension `OpenAPI.Generator.Profile+describing Tests` {

    @Test
    func `a description that is no object is left for the reader to refuse`() throws {
        let profile = try Read.profile(
            #"{"namespace": "Shop", "also": ["b.json"], "renames": {"b.json": {"a": "b"}}, "paths": {"/a": "/b"}, "parameters": {"a": null}}"#
        )

        #expect(try profile.description([], with: [[]]) == [])
        #expect(throws: OpenAPI.Error.unexpected(1, at: JSON_Schema.Location())) { try profile.description([], with: [1]) }
    }

    @Test
    func `a member that two descriptions both give in another shape is refused where it differs`() throws {
        let profile = OpenAPI.Generator.Profile(namespace: "Shop")

        #expect(try profile.description(["paths": [:], "components": 1], with: [["components": 1]])["components"] == 1)
        #expect(throws: OpenAPI.Error.unexpected(2, at: JSON_Schema.Location(["components"]))) {
            try profile.description(["components": 1], with: [["components": 2]])
        }
    }

    @Test
    func `a path of the further paths takes its place among the paths, and the others stay`() throws {
        let profile = try Read.profile(#"{"namespace": "Shop", "paths": {"?a": "/a"}}"#)
        let described = try profile.description(["x-ms-paths": ["?a": ["get": [:]], "?b": ["get": [:]]]])

        #expect(described == ["x-ms-paths": ["?b": ["get": [:]]], "paths": ["/a": ["get": [:]]]])
    }

    @Test
    func `a rename follows the references in lists, and leaves every other value`() throws {
        let profile = try Read.profile(#"{"namespace": "Shop", "also": ["b.json"], "renames": {"b.json": {"error": "other"}}}"#)
        let further = ##"{"components": {"schemas": {"error": {"maximum": 3}, "all": {"anyOf": [{"$ref": "#/components/schemas/error"}, true]}}}}"##
        let described = try profile.description(["components": ["schemas": [:]]], with: [try Read.value(further)])

        #expect(
            described["components"]?["schemas"]
                == (try Read.value(##"{"other": {"maximum": 3}, "all": {"anyOf": [{"$ref": "#/components/schemas/other"}, true]}}"##))
        )
    }

    @Test
    func `a parameter that only a further description has keeps its name`() throws {
        let described = try OpenAPI.Generator.Profile(namespace: "Shop").description(
            ["components": ["parameters": ["a": ["name": "a"]]]],
            with: [["components": ["parameters": ["b": ["name": "b"]]]]]
        )

        #expect(described == ["components": ["parameters": ["a": ["name": "a"], "b": ["name": "b"]]]])
    }

    @Test
    func `a number stated inside a value that is neither an object nor a list is refused`() throws {
        #expect(throws: OpenAPI.Error.unexpected("number", at: JSON_Schema.Location(["c", "type"]))) {
            try Read.profile(#"{"namespace": "Shop", "integers": ["/c/type/a"]}"#).description(["c": ["type": "number"]])
        }
    }

    @Test
    func `a correction of members takes the place of a value that has none`() throws {
        #expect(try Read.profile(#"{"namespace": "Shop", "corrections": {"a": {"b": 1}}}"#).description(["a": 3]) == ["a": ["b": 1]])
    }

    @Test
    func `a reference into a component that has no such part stays as it is`() throws {
        let schemas = ##"""
            {"a": {"allOf": [{"type": "string"}]}, "b": {"$ref": "#/components/schemas/a/allOf/1"}, "c": {"$ref": "#/components/schemas/a/anyOf"},
             "d": {"$ref": "#/components/schemas/a/allOf/0/type/x"}}
            """##

        #expect(try Self.schemas(schemas) == (try Read.value(schemas)))
    }

    @Test
    func `a reference beside words alone in an allOf is that reference with those words, and beside anything else it is not`() throws {
        let schemas = try Self.schemas(
            ##"""
            {"a": {"allOf": [{"$ref": "#/a"}, {"description": "A.", "title": "a"}], "title": "own"}, "b": {"allOf": [{"$ref": "#/a"}, true]},
             "c": {"allOf": [{"$ref": "#/a"}, {"$ref": "#/b"}]}, "d": {"allOf": [{"$ref": "#/a"}, {"type": "object"}]}}
            """##
        )

        #expect(schemas?["a"] == ["$ref": "#/a", "title": "own", "description": "A."])
        #expect(schemas?["b"]?["allOf"] == [["$ref": "#/a"], true])
        #expect(schemas?["c"]?["allOf"] == [["$ref": "#/a"], ["$ref": "#/b"]])
        #expect(schemas?["d"]?["allOf"] == [["$ref": "#/a"], ["type": "object"]])
    }
}

extension `OpenAPI.Generator.Profile+describing Tests` {

    @Test
    func `a schema that extends a base of a union takes over the base's parts, properties and required names`() throws {
        let schemas = try Self.schemas(
            ##"""
            {"Part": {"allOf": [{"$ref": "#/components/schemas/Root"}], "required": ["type", "id"], "properties": {"type": {}, "id": {}},
                      "discriminator": {"propertyName": "type", "mapping": {"text": "Text", "again": "#/components/schemas/Text", "none": 1}}},
             "Text": {"allOf": [{"$ref": "#/components/schemas/Part"}, {"type": "object"}], "required": ["id"]}, "Root": {}, "Other": {"type": "object"}}
            """##
        )

        #expect(schemas?["Part"]?["oneOf"] == [["$ref": "#/components/schemas/Text"]])
        #expect(
            schemas?["Text"] == [
                "allOf": [["type": "object"], ["$ref": "#/components/schemas/Root"]], "required": ["id", "type"], "properties": ["type": [:], "id": [:]],
            ]
        )
        #expect(schemas?["Other"] == ["type": "object"])
    }

    @Test
    func `a schema that extends a bare base has no required names of its own`() throws {
        let schemas = try Self.schemas(
            ##"""
            {"Part": {"discriminator": {"propertyName": "type", "mapping": {"text": "Text"}}}, "Text": {"allOf": [{"$ref": "#/components/schemas/Part"}]}}
            """##
        )

        #expect(schemas?["Text"] == ["properties": [:]])
    }

    @Test
    func `a base whose discriminator names a schema that does not extend it stays a schema`() throws {
        let schemas = ##"""
            {"Part": {"discriminator": {"propertyName": "type", "mapping": {"text": "Text"}}}, "Text": {"type": "object"}}
            """##

        #expect(try Self.schemas(schemas) == (try Read.value(schemas)))
    }

    @Test
    func `what a parameter or header correction cannot reach is passed over`() throws {
        let profile = try Read.profile(#"{"namespace": "Shop", "parameters": {"a": null}, "headers": {"b": {"description": "B."}}}"#)
        let described = try profile.description([
            "paths": [
                "/x": "a note", "/y": ["get": ["parameters": [["name": "a"]], "responses": ["204": ["description": ""], "200": ["headers": ["b": ["type": "string"]]]]]],
            ]
        ])

        #expect(described["paths"]?["/x"] == "a note")
        #expect(described["paths"]?["/y"]?["get"]?["parameters"] == [])
        #expect(described["paths"]?["/y"]?["get"]?["responses"] == ["204": ["description": ""], "200": ["headers": ["b": ["type": "string", "description": "B."]]]])
    }
}

extension `OpenAPI.Generator.Profile+describing Tests` {

    @Test
    func `what a correction takes out of a component tells it apart from no other`() throws {
        let profile = try Read.profile(#"{"namespace": "Shop", "corrections": {"components": {"parameters": {"id": {"x-note": null}}}}}"#)
        let held: IETF.RFC.`8259`.Value = ["components": ["parameters": ["id": ["name": "id", "x-note": "a"]]]]
        let further: IETF.RFC.`8259`.Value = ["components": ["parameters": ["id": ["name": "id", "x-note": "b"]]]]

        #expect(try profile.description(held, with: [further]) == ["components": ["parameters": ["id": ["name": "id"]]]])
    }

    @Test
    func `a correction of a single description comes after its paths have moved`() throws {
        let profile = try Read.profile(#"{"namespace": "Shop", "paths": {"/a": "/b"}, "corrections": {"paths": {"/a": null}}}"#)

        #expect(try profile.description(["paths": ["/a": ["get": [:]]]]) == ["paths": ["/b": ["get": [:]]]])
    }

    @Test
    func `an address that gives a parameter another name gives it to the parameters of the path and of its operations`() throws {
        let profile = try Read.profile(#"{"namespace": "Shop", "paths": {"/a/{sid}.json": "/a/{orderSid}.json"}}"#)
        let sid: IETF.RFC.`8259`.Value = ["name": "sid", "in": "path"]
        let (given, query): (IETF.RFC.`8259`.Value, IETF.RFC.`8259`.Value) = (["name": "orderSid", "in": "path"], ["name": "sid", "in": "query"])

        #expect(
            try profile.description(["paths": ["/a/{sid}.json": ["parameters": [sid], "get": ["parameters": [sid, query]], "post": [:]]]])
                == ["paths": ["/a/{orderSid}.json": ["parameters": [given], "get": ["parameters": [given, query]], "post": [:]]]]
        )
    }

    @Test
    func `a profile that corrects parameters leaves headers as they are, and the other way round`() throws {
        let get: IETF.RFC.`8259`.Value = [
            "parameters": [["name": "a"], ["name": "b"]], "responses": ["200": ["headers": ["c": ["type": "string"], "d": ["type": "string"]]]],
        ]
        let described = { (profile: String) in try Read.profile(profile).description(["paths": ["/x": ["get": get]]])["paths"]?["/x"]?["get"] }
        let parameters = try described(#"{"namespace": "Shop", "parameters": {"a": null}}"#)
        let headers = try described(#"{"namespace": "Shop", "headers": {"c": null}}"#)

        #expect(parameters?["parameters"] == [["name": "b"]])
        #expect(parameters?["responses"] == get["responses"])
        #expect(headers?["parameters"] == get["parameters"])
        #expect(headers?["responses"] == ["200": ["headers": ["d": ["type": "string"]]]])
    }
}
