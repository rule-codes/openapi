import OpenAPI
import Testing

@Suite struct `OpenAPI Tests` {}

extension `OpenAPI Tests` {
    static func members(_ value: IETF.RFC.`8259`.Value) -> [String: String] {
        switch value {
        case .object(let object):
            var all: [String: String] = object.isEmpty ? ["": "{}"] : [:]
            for member in object {
                for (path, leaf) in members(member.value) { all["/" + member.key + path] = leaf }
            }
            return all

        case .array(let array):
            var all: [String: String] = array.isEmpty ? ["": "[]"] : [:]
            for (index, element) in array.enumerated() {
                for (path, leaf) in members(element) { all["/\(index)" + path] = leaf }
            }
            return all

        default:
            return ["": String(describing: value)]
        }
    }

    @Test(arguments: [Fixture.complete, .least])
    func `a document is read and written back with every member it had`(_ fixture: Fixture) throws {
        let value = try fixture.value()
        let document = try OpenAPI.Document(value)

        #expect(Self.members(document.value) == Self.members(value))
        #expect(try OpenAPI.Document(document.value) == document)
    }

    @Test
    func `no field that the specification names is left among the extensions`() throws {
        let document = try OpenAPI.Document(Fixture.complete.value())
        let item = try #require(document.paths?.items["/items/{id}"])

        #expect(document.extensions.names == ["x-root"])
        #expect(document.components?.extensions.names == ["x-comp"])
        #expect(document.paths?.extensions.names == ["x-paths"])
        #expect(item.extensions.names == ["x-item"])
        #expect(item.operations[.get]?.extensions.names == [])
        #expect(item.operations[.post]?.extensions.names == ["x-op"])
        #expect(item.operations[.get]?.responses?.statuses.names == ["200", "4XX"])
        #expect(item.operations[.get]?.responses?.extensions.names == ["x-kept"])
    }
}

extension `OpenAPI Tests` {
    @Test
    func `a reference is followed to its component, through another reference and an escaped name`() throws {
        let document = try OpenAPI.Document(Fixture.complete.value())
        let alias = OpenAPI.Component<OpenAPI.Parameter>.reference(.init(.init(unchecked: "#/components/parameters/alias")))
        let example = OpenAPI.Component<OpenAPI.Example>.reference(.init(.init(unchecked: "#/components/examples/a~1b")))

        #expect(try document.resolve(alias, in: \.parameters).name == "id")
        #expect(try document.resolve(example, in: \.examples).summary == "s")
        #expect(try document.schema(.init(unchecked: "#/components/schemas/Any")) == .boolean(true))
    }

    @Test
    func `a schema says whether it is nullable and what tells its members apart`() throws {
        let document = try OpenAPI.Document(Fixture.complete.value())
        let pet = try #require(document.components?.schemas?["Pet"])
        let item = try #require(document.components?.schemas?["Item"])
        guard case .object(let object) = item else { return }
        let nullable = object.keywords.flatMap { keyword -> [Bool] in
            if case .properties(let members) = keyword { members.map(\.schema.nullable) } else { [] }
        }

        #expect(try pet.discriminator?.property == "kind")
        #expect(try pet.discriminator?.mapping?["item"] == "#/components/schemas/Item")
        #expect(try item.discriminator == nil)
        #expect(nullable == [false, true])
    }

    @Test
    func `a path is its segments, and a segment its literals and parameters`() throws {
        let path = try #require(OpenAPI.Path("/repos/{owner}/{base}...{head}/Calls.{format}"))

        #expect(
            path.segments == [
                .init([.literal("repos")]),
                .init([.parameter("owner")]),
                .init([.parameter("base"), .literal("..."), .parameter("head")]),
                .init([.literal("Calls."), .parameter("format")]),
            ]
        )
        #expect(path.description == "/repos/{owner}/{base}...{head}/Calls.{format}")
        #expect(OpenAPI.Path("/")?.segments == [])
        #expect(OpenAPI.Path("/a/")?.description == "/a/")
    }

    @Test
    func `a map keeps the order in which its names came`() {
        var map: OpenAPI.Map<String> = ["b": "1", "a": "2", "c": "3"]
        map["a"] = nil
        map["b"] = "4"
        map["a"] = "5"

        #expect(map.names == ["b", "c", "a"])
        #expect(map.map(\.element) == ["4", "3", "5"])
        #expect(map.count == 3)
        #expect(!map.isEmpty)
    }
}

extension `OpenAPI Tests` {
    @Test(arguments: ["items", "/{}", "/{a", "/a}", "/{a{b}}"])
    func `a text that is no path template is refused`(_ text: String) {
        #expect(OpenAPI.Path(text) == nil)
    }

    @Test
    func `a missing or wrong field is refused with its place`() {
        let missing: IETF.RFC.`8259`.Value = ["openapi": "3.1.0", "info": ["title": "t"]]
        let wrong: IETF.RFC.`8259`.Value = ["openapi": "3.1.0", "info": ["title": 1, "version": "1"]]
        let schema: IETF.RFC.`8259`.Value = [
            "openapi": "3.1.0", "info": ["title": "t", "version": "1"], "components": ["schemas": ["A": 3]],
        ]

        #expect(throws: OpenAPI.Error.missing("version", at: .init(["info"]))) { try OpenAPI.Document(missing) }
        #expect(throws: OpenAPI.Error.unexpected(1, at: .init(["info", "title"]))) { try OpenAPI.Document(wrong) }
        #expect(throws: OpenAPI.Error.schema(.schema(3), at: .init(["components", "schemas", "A"]))) {
            try OpenAPI.Document(schema)
        }
    }

    @Test
    func `a version of the specification that is none and an address that is none are refused, and any version of the API is kept`() throws {
        let unversioned: IETF.RFC.`8259`.Value = ["openapi": "three", "info": ["title": "t", "version": "1"]]
        let unaddressed: IETF.RFC.`8259`.Value = [
            "openapi": "3.1.0", "info": ["title": "t", "version": "1", "contact": ["email": "nobody"]],
        ]
        let free: IETF.RFC.`8259`.Value = ["openapi": "3.0.3", "info": ["title": "t", "version": "2025-03-31.basil"]]

        #expect(throws: OpenAPI.Error.unexpected("three", at: .init(["openapi"]))) { try OpenAPI.Document(unversioned) }
        #expect(throws: OpenAPI.Error.unexpected("nobody", at: .init(["info", "contact", "email"]))) {
            try OpenAPI.Document(unaddressed)
        }
        #expect(try OpenAPI.Document(free).version == Version.Semantic(major: 3, minor: 0, patch: 3))
        #expect(try OpenAPI.Document(free).info.version == Version.Opaque("2025-03-31.basil"))
    }

    @Test
    func `a reference that leads nowhere or to itself is refused`() throws {
        let document = try OpenAPI.Document(Fixture.complete.value())
        for name in ["loop", "none"] {
            let target = IETF.RFC.`3986`.URI(unchecked: "#/components/parameters/\(name)")
            #expect(throws: OpenAPI.Error.unresolved(target)) {
                try document.resolve(.reference(.init(target)), in: \.parameters)
            }
        }
        let far = IETF.RFC.`3986`.URI(unchecked: "https://a.example/schema.json")
        #expect(throws: OpenAPI.Error.unresolved(far)) { try document.schema(far) }
    }
}
