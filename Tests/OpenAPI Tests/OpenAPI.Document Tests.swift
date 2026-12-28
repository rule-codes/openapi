import OpenAPI
import Testing

@Suite struct `OpenAPI.Document Tests` {

    static func address(_ text: String) -> IETF.RFC.`3986`.URI { .init(unchecked: text) }

    static func read(_ members: IETF.RFC.`8259`.Object) throws -> OpenAPI.Document {
        var document: IETF.RFC.`8259`.Object = ["openapi": "3.1.0", "info": ["title": "t", "version": "1"]]
        for (name, member) in members { document[name] = member }
        return try OpenAPI.Document(.object(document))
    }

    @Test
    func `a document made in code writes the fields that the specification names, in its order`() throws {
        let documentation = OpenAPI.Documentation(url: Self.address("https://a.example/d"), description: "d", extensions: ["x-d": 1])
        let answer = OpenAPI.Component<OpenAPI.Response>.reference(
            .init(Self.address("#/components/responses/r"), summary: "s", description: "d", extensions: ["x-r": 1])
        )
        let responses = OpenAPI.Responses(["200": answer], default: answer, extensions: ["x-s": 1])
        let body = OpenAPI.Body(content: ["text/plain": .init()], description: "d", required: true, extensions: ["x-b": 1])
        let operation = OpenAPI.Operation(body: .inline(body), responses: responses)
        let server = OpenAPI.Server(
            template: "https://{r}.example",
            description: "d",
            variables: ["r": .init(default: "eu", enum: ["eu"], description: "d", extensions: ["x-v": 1])],
            extensions: ["x-e": 1]
        )
        let item = OpenAPI.Item([.post: operation], summary: "s", description: "d", servers: [server], parameters: [], extensions: ["x-i": 1])
        let flow = OpenAPI.Security.Flow(
            scopes: ["read": "r"],
            authorization: Self.address("https://a.example/a"),
            token: Self.address("https://a.example/t"),
            refresh: Self.address("https://a.example/f"),
            extensions: ["x-f": 1]
        )
        let info = OpenAPI.Info(
            title: "t",
            version: .init("1"),
            summary: "s",
            description: "d",
            terms: Self.address("https://a.example/terms"),
            contact: .init(name: "n", url: Self.address("https://a.example"), extensions: ["x-c": 1]),
            license: .init(name: "MIT", identifier: "MIT", url: Self.address("https://a.example/l"), extensions: ["x-l": 1]),
            extensions: ["x-n": 1]
        )
        let document = OpenAPI.Document(
            version: .init(major: 3, minor: 1, patch: 0),
            info: info,
            paths: .init(["/a": item], extensions: ["x-p": 1]),
            components: .init(
                schemes: ["o": .inline(.init(.oauth(.init(password: flow)), description: "d", extensions: ["x-o": 1]))],
                callbacks: ["c": .inline(.init(["{$url}": .init(reference: Self.address("#/components/pathItems/i"))], extensions: ["x-k": 1]))]
            ),
            tags: [.init(name: "t", description: "d", documentation: documentation, extensions: ["x-t": 1])]
        )
        let reference: IETF.RFC.`8259`.Value = [
            "$ref": "#/components/responses/r", "summary": "s", "description": "d", "x-r": 1,
        ]
        let written: IETF.RFC.`8259`.Value = [
            "openapi": "3.1.0",
            "info": [
                "title": "t", "summary": "s", "description": "d", "termsOfService": "https://a.example/terms",
                "contact": ["name": "n", "url": "https://a.example", "x-c": 1],
                "license": ["name": "MIT", "identifier": "MIT", "url": "https://a.example/l", "x-l": 1], "version": "1", "x-n": 1,
            ],
            "paths": [
                "/a": [
                    "summary": "s", "description": "d",
                    "post": [
                        "requestBody": ["description": "d", "content": ["text/plain": [:]], "required": true, "x-b": 1],
                        "responses": ["200": reference, "default": reference, "x-s": 1],
                    ],
                    "servers": [
                        [
                            "url": "https://{r}.example", "description": "d",
                            "variables": ["r": ["enum": ["eu"], "default": "eu", "description": "d", "x-v": 1]], "x-e": 1,
                        ]
                    ],
                    "parameters": [], "x-i": 1,
                ],
                "x-p": 1,
            ],
            "components": [
                "securitySchemes": [
                    "o": [
                        "type": "oauth2",
                        "flows": [
                            "password": [
                                "authorizationUrl": "https://a.example/a", "tokenUrl": "https://a.example/t",
                                "refreshUrl": "https://a.example/f", "scopes": ["read": "r"], "x-f": 1,
                            ]
                        ],
                        "description": "d", "x-o": 1,
                    ]
                ],
                "callbacks": ["c": ["{$url}": ["$ref": "#/components/pathItems/i"], "x-k": 1]],
            ],
            "tags": [
                [
                    "name": "t", "description": "d", "externalDocs": ["description": "d", "url": "https://a.example/d", "x-d": 1],
                    "x-t": 1,
                ]
            ],
        ]
        #expect(document.value == written)
        #expect(try OpenAPI.Document(written) == document)
    }

    @Test(
        arguments: [
            ("examples", ["summary": "s", "value": 1, "x-kept": 2]),
            ("headers", ["required": true, "examples": ["e": ["x-kept": 1]], "x-kept": 2]),
            ("links", ["operationId": "o", "x-kept": 2]),
            ("parameters", ["name": "n", "in": "query", "examples": ["e": ["value": 1]], "x-kept": 2]),
            ("requestBodies", ["content": ["a/b": ["encoding": ["f": ["contentType": "text/plain", "x-kept": 1]], "x-kept": 2]]]),
            ("responses", ["description": "d", "x-kept": 2]),
            ("securitySchemes", ["type": "oauth2", "flows": ["x-kept": 2]]),
        ] as [(String, IETF.RFC.`8259`.Value)]
    )
    func `a component keeps its examples and what the specification does not name`(_ kind: String, _ value: IETF.RFC.`8259`.Value) throws {
        #expect(try Self.read(["components": .object(.init([(key: kind, value: ["c": value])]))]).value["components"]?[kind]?["c"] == value)
    }

    @Test
    func `the discriminator of a schema is the one made in code`() throws {
        let schema = try JSON_Schema(["discriminator": ["propertyName": "kind", "mapping": ["a": "A"], "x-d": 1]])
        #expect(try schema.discriminator == OpenAPI.Discriminator(property: "kind", mapping: ["a": "A"], extensions: ["x-d": 1]))
        #expect(!JSON_Schema.boolean(true).nullable)
    }

    @Test
    func `a value of the wrong kind is refused with its place`() {
        let wrong: [(IETF.RFC.`8259`.Object, OpenAPI.Error)] = [
            (["tags": 1], .unexpected(1, at: .init(["tags"]))),
            (["tags": [["name": 1]]], .unexpected(1, at: .init(["tags", "0", "name"]))),
            (["paths": []], .unexpected([], at: .init(["paths"]))),
            (
                ["paths": ["/a": ["get": ["deprecated": "no"]]]],
                .unexpected("no", at: .init(["paths", "/a", "get", "deprecated"]))
            ),
            (
                ["components": ["securitySchemes": ["k": ["type": "none"]]]],
                .unexpected("none", at: .init(["components", "securitySchemes", "k", "type"]))
            ),
            (
                ["components": ["parameters": ["p": ["name": "n", "in": "body"]]]],
                .unexpected("body", at: .init(["components", "parameters", "p", "in"]))
            ),
        ]
        for (members, error) in wrong { #expect(throws: error) { try Self.read(members) } }
    }

    @Test
    func `a schema's bounds that say with true or false whether they are open take the later form, at any depth`() throws {
        let old: IETF.RFC.`8259`.Value = ["minimum": 1, "exclusiveMinimum": true, "maximum": 2, "exclusiveMaximum": false]
        let new: IETF.RFC.`8259`.Value = ["exclusiveMinimum": 1, "maximum": 2]
        let schema: IETF.RFC.`8259`.Value = [
            "properties": ["a": old], "items": old, "allOf": [old, true], "not": old, "x-kept": old,
        ]
        let read = try Self.read(["components": ["schemas": ["S": schema]]]).components?.schemas?["S"]
        #expect(read?.value == ["properties": ["a": new], "items": new, "allOf": [new, true], "not": new, "x-kept": old])
        #expect(throws: OpenAPI.Error.self) { try Self.read(["components": ["schemas": ["S": ["properties": 1]]]]) }
    }

    @Test
    func `a name is read from a reference to a component of its kind alone`() {
        func name(_ target: String, _ kind: PartialKeyPath<OpenAPI.Components>) -> String? {
            OpenAPI.Components.name(of: Self.address(target), in: kind)
        }
        #expect(name("#/components/schemas/a~1b~0c", \.schemas) == "a/b~c")
        #expect(name("#/components/requestBodies/b", \.bodies) == "b")
        #expect(name("#/components/schemas/Two%20Words", \.schemas) == "Two Words")
        #expect(name("#/components/schemas/a", \.headers) == nil)
        #expect(name("#/components/schemas/", \.schemas) == nil)
        #expect(name("#/components/schemas/a/b", \.schemas) == nil)
        #expect(name("#/components/x-kept/a", \.extensions) == nil)
    }
}
