import OpenAPI
import Testing

@Suite struct `OpenAPI.2.0 Tests` {

    static let swagger: IETF.RFC.`8259`.Value = [
        "swagger": "2.0",
        "info": ["title": "Shop", "version": "1"],
        "host": "shop.example",
        "basePath": "/v1",
        "schemes": ["https"],
        "consumes": ["application/json"],
        "produces": ["application/json"],
        "definitions": [
            "Order": ["type": "object", "properties": ["note": ["type": "string", "x-nullable": true]]]
        ],
        "parameters": [
            "Limit": ["name": "limit", "in": "query", "type": "integer", "minimum": 1, "exclusiveMinimum": true]
        ],
        "securityDefinitions": ["key": ["type": "basic"]],
        "paths": [
            "/orders": [
                "get": [
                    "parameters": [
                        ["$ref": "#/parameters/Limit"],
                        ["name": "tag", "in": "query", "type": "array", "items": ["type": "string"], "collectionFormat": "multi"],
                        ["name": "state", "in": "query", "type": "array", "items": ["type": "string"]],
                    ],
                    "responses": ["200": ["description": "", "schema": ["type": "array", "items": ["$ref": "#/definitions/Order"]]]],
                ],
                "post": [
                    "parameters": [["name": "order", "in": "body", "required": true, "schema": ["$ref": "#/definitions/Order"]]],
                    "responses": ["201": ["description": "made"]],
                ],
            ],
            "/files": [
                "post": [
                    "consumes": ["multipart/form-data"],
                    "parameters": [["name": "data", "in": "formData", "type": "file", "required": true]],
                    "responses": ["204": ["description": ""]],
                ]
            ],
        ],
    ]

    @Test
    func `a Swagger 2.0 description is read with each of its operations`() throws {
        let document = try OpenAPI.Document(Self.swagger)
        let paths = try #require(document.paths)
        #expect(paths.items.reduce(0) { $0 + $1.element.operations.count } == 3)
        #expect(document.version.description == "3.0.3")
        #expect(document.servers?.map(\.template) == ["https://shop.example/v1"])
        #expect(document.components?.schemas?["Order"] != nil)
        #expect(document.components?.schemes?["key"] != nil)
    }

    @Test
    func `parameters and bodies of Swagger 2.0 take the neutral forms`() throws {
        let document = try OpenAPI.Document(Self.swagger)
        let list = try #require(document.paths?.items["/orders"]?.operations[.get])
        let parameters = try #require(list.parameters).map { component in
            try document.resolve(component, in: \.parameters)
        }
        #expect(parameters.map(\.explode) == [nil, true, false])
        #expect(parameters.map(\.style) == [nil, .form, .form])
        #expect(parameters[0].schema?.value == ["type": "integer", "exclusiveMinimum": 1])
        let response = try #require(list.responses?.statuses["200"])
        let content = try document.resolve(response, in: \.responses).content
        #expect(content?["application/json"]?.schema?.value["items"]?["$ref"] == "#/components/schemas/Order")
        let create = try #require(document.paths?.items["/orders"]?.operations[.post]?.body)
        #expect(try document.resolve(create, in: \.bodies).content.names == ["application/json"])
        let upload = try #require(document.paths?.items["/files"]?.operations[.post]?.body)
        let form = try document.resolve(upload, in: \.bodies).content["multipart/form-data"]?.schema
        #expect(form?.value["properties"]?["data"] == ["type": "string", "format": "binary"])
    }
}

extension `OpenAPI.2.0 Tests` {

    static func converted(_ members: IETF.RFC.`8259`.Object) throws -> IETF.RFC.`8259`.Value {
        var description: IETF.RFC.`8259`.Object = ["swagger": "2.0", "info": ["title": "Shop", "version": "1"]]
        for (name, member) in members { description[name] = member }
        return try OpenAPI.Document(.object(description)).value
    }

    static func operation(
        _ operation: IETF.RFC.`8259`.Value,
        with members: IETF.RFC.`8259`.Object = [:]
    ) throws -> IETF.RFC.`8259`.Value? {
        var members = members
        members["paths"] = ["/orders": ["post": operation]]
        return try converted(members)["paths"]?["/orders"]?["post"]
    }

    @Test
    func `the address of a server is its scheme, its host and its base path`() throws {
        #expect(
            try Self.converted(["host": "a.example", "basePath": "/v1", "schemes": ["https", "wss"]])["servers"]
                == [["url": "https://a.example/v1"], ["url": "wss://a.example/v1"]]
        )
        #expect(try Self.converted(["host": "a.example"])["servers"] == [["url": "https://a.example"]])
        #expect(
            try Self.converted(["basePath": "/v1", "schemes": ["http"]]) == [
                "openapi": "3.0.3", "info": ["title": "Shop", "version": "1"], "servers": [["url": "/v1"]], "paths": [:],
                "x-schemes": ["http"],
            ]
        )
        #expect(
            try Self.converted(["x-kept": 1]) == [
                "openapi": "3.0.3", "info": ["title": "Shop", "version": "1"], "paths": [:], "x-kept": 1,
            ]
        )
    }

    @Test
    func `a schema keeps its keywords, and its references point at the components`() throws {
        let definitions: IETF.RFC.`8259`.Value = [
            "Pet": [
                "type": "object",
                "discriminator": "kind",
                "properties": ["owner": ["$ref": "#/definitions/Owner"], "tags": ["type": "array", "items": ["x-nullable": true]]],
                "additionalProperties": ["$ref": "#/definitions/Owner"],
                "allOf": [["$ref": "#/definitions/Owner"], ["type": "file"]],
                "x-kept": 1,
            ],
            "Owner": ["type": "array", "items": ["type": "string"], "collectionFormat": "csv"],
            "Any": true, "Kind": ["discriminator": ["propertyName": "kind"]],
        ]
        #expect(
            try Self.converted(["definitions": definitions])["components"] == [
                "schemas": [
                    "Pet": [
                        "type": "object",
                        "discriminator": ["propertyName": "kind"],
                        "properties": [
                            "owner": ["$ref": "#/components/schemas/Owner"], "tags": ["type": "array", "items": ["nullable": true]],
                        ],
                        "additionalProperties": ["$ref": "#/components/schemas/Owner"],
                        "allOf": [["$ref": "#/components/schemas/Owner"], ["type": "string", "format": "binary"]],
                        "x-kept": 1,
                    ],
                    "Owner": ["type": "array", "items": ["type": "string"], "x-collectionFormat": "csv"],
                    "Any": true, "Kind": ["discriminator": ["propertyName": "kind"]],
                ]
            ]
        )
    }

    @Test(
        arguments: [
            ("csv", "query", ["style": "form", "explode": false]), ("csv", "path", ["style": "simple", "explode": false]),
            ("multi", "query", ["style": "form", "explode": true]), ("ssv", "query", ["style": "spaceDelimited", "explode": false]),
            ("pipes", "query", ["style": "pipeDelimited", "explode": false]), ("tsv", "query", ["x-collectionFormat": "tsv"]),
        ] as [(String, String, IETF.RFC.`8259`.Object)]
    )
    func `a list in a parameter is separated as its collection format says`(
        _ format: String,
        _ place: String,
        _ style: IETF.RFC.`8259`.Object
    ) throws {
        let parameter: IETF.RFC.`8259`.Value = [
            "name": "tags", "in": .string(place), "description": "d", "required": true, "allowEmptyValue": false, "type": "array",
            "items": ["type": "string"], "collectionFormat": .string(format), "x-kept": 1,
        ]
        let converted = try Self.converted(["parameters": ["Tags": parameter]])["components"]?["parameters"]?["Tags"]
        var expected: IETF.RFC.`8259`.Object = [
            "name": "tags", "in": .string(place), "description": "d", "required": true, "allowEmptyValue": false,
        ]
        for (name, member) in style where !name.hasPrefix("x-") { expected[name] = member }
        expected["schema"] = ["type": "array", "items": ["type": "string"]]
        for (name, member) in style where name.hasPrefix("x-") { expected[name] = member }
        expected["x-kept"] = 1
        #expect(converted == .object(expected))
    }

    @Test
    func `a parameter named beside the paths is a shared parameter or a shared body, and a shared field is neither`() throws {
        let components = try Self.converted([
            "consumes": ["text/plain"],
            "parameters": [
                "Limit": ["name": "limit", "in": "query", "type": "integer"],
                "Order": [
                    "name": "order", "in": "body", "description": "d", "required": true, "schema": ["$ref": "#/definitions/Order"],
                    "x-kept": 1,
                ],
                "File": ["name": "file", "in": "formData", "type": "file"],
            ],
        ])["components"]
        #expect(
            components == [
                "parameters": ["Limit": ["name": "limit", "in": "query", "schema": ["type": "integer"]]],
                "requestBodies": [
                    "Order": [
                        "description": "d", "content": ["text/plain": ["schema": ["$ref": "#/components/schemas/Order"]]],
                        "required": true, "x-name": "order", "x-kept": 1,
                    ]
                ],
            ]
        )
    }

    @Test
    func `what the operations of a path share is passed on to each, unless an operation states its own`() throws {
        let shared: IETF.RFC.`8259`.Object = [
            "parameters": [
                "Order": ["name": "order", "in": "body", "schema": ["type": "string"]],
                "a/b~": ["name": "limit", "in": "query", "type": "integer"],
            ],
            "paths": [
                "x-kept": 1,
                "/orders": [
                    "parameters": [["$ref": "#/parameters/Order"], ["$ref": "#/parameters/a~1b~0"]],
                    "post": ["responses": [:]],
                    "put": ["parameters": [["name": "order", "in": "body", "schema": ["type": "integer"]]], "responses": [:]],
                    "x-item": 2,
                ],
            ],
        ]
        #expect(
            try Self.converted(shared)["paths"] == [
                "/orders": [
                    "put": [
                        "requestBody": ["content": ["application/json": ["schema": ["type": "integer"]]], "x-name": "order"],
                        "responses": [:],
                    ],
                    "post": ["requestBody": ["$ref": "#/components/requestBodies/Order"], "responses": [:]],
                    "parameters": [["$ref": "#/components/parameters/a~1b~0"]],
                    "x-item": 2,
                ],
                "x-kept": 1,
            ]
        )
    }

    @Test
    func `a shared body has the types of the operation that takes it`() throws {
        let members: IETF.RFC.`8259`.Object = [
            "parameters": ["Patch": ["name": "patch", "in": "body", "schema": ["$ref": "#/definitions/Patch"]]]
        ]
        let patch = try Self.operation(
            ["consumes": ["application/merge-patch+json"], "parameters": [["$ref": "#/parameters/Patch"]], "responses": [:]],
            with: members
        )
        #expect(
            patch?["requestBody"]?["content"] == ["application/merge-patch+json": ["schema": ["$ref": "#/components/schemas/Patch"]]]
        )
    }

    @Test(
        arguments: [
            (["$ref": "#/definitions/Order"], "application/json"), (["type": "object"], "application/json"),
            (["type": "string", "format": "binary"], "*/*"),
        ] as [(IETF.RFC.`8259`.Value, String)]
    )
    func `a body of any type is JSON where its schema is no text`(schema: IETF.RFC.`8259`.Value, type: String) throws {
        let operation = try Self.operation([
            "consumes": ["*/*"], "parameters": [["name": "order", "in": "body", "schema": schema]], "responses": [:],
        ])
        #expect(operation?["requestBody"]?["content"]?.object?.map(\.key) == [type])
    }

    @Test
    func `a shared body stays beside the parameters of an operation that have another name or place`() throws {
        let body: IETF.RFC.`8259`.Value = ["name": "order", "in": "body", "schema": ["type": "string"]]
        let limit: IETF.RFC.`8259`.Value = ["name": "limit", "in": "query", "type": "integer"]
        let paths: IETF.RFC.`8259`.Value = ["/orders": ["parameters": [body], "post": ["parameters": [limit], "responses": [:]]]]
        #expect(
            try Self.converted(["paths": paths])["paths"]?["/orders"]?["post"] == [
                "parameters": [["name": "limit", "in": "query", "schema": ["type": "integer"]]],
                "requestBody": ["content": ["application/json": ["schema": ["type": "string"]]], "x-name": "order"],
                "responses": [:],
            ]
        )
    }

    @Test
    func `fields of a form are the properties of one body`() throws {
        let plain = try Self.operation([
            "parameters": [
                ["name": "tags", "in": "formData", "type": "array", "items": ["type": "string"], "collectionFormat": "multi"],
                ["name": "note", "in": "formData", "type": "string", "required": true, "description": "d", "x-kept": 1],
            ],
            "schemes": ["https"], "responses": [:], "x-operation": 2,
        ])
        #expect(
            plain == [
                "requestBody": [
                    "content": [
                        "application/x-www-form-urlencoded": [
                            "schema": [
                                "type": "object",
                                "properties": [
                                    "tags": ["type": "array", "items": ["type": "string"]],
                                    "note": ["type": "string", "description": "d", "x-kept": 1],
                                ],
                                "required": ["note"],
                            ],
                            "encoding": ["tags": ["style": "form", "explode": true]],
                        ]
                    ],
                    "required": true,
                ],
                "responses": [:], "x-schemes": ["https"], "x-operation": 2,
            ]
        )
        let field: IETF.RFC.`8259`.Value = ["name": "note", "in": "formData", "type": "string"]
        let stated = try Self.operation(["consumes": ["multipart/form-data"], "parameters": [field], "responses": [:]])
        #expect(
            stated?["requestBody"] == [
                "content": [
                    "multipart/form-data": ["schema": ["type": "object", "properties": ["note": ["type": "string"]]]]
                ]
            ]
        )
    }

    @Test
    func `a field that a path and its operation both state is one field, the operation's`() throws {
        func field(_ type: String) -> IETF.RFC.`8259`.Value { ["name": "note", "in": "formData", "type": .string(type), "required": true] }
        let paths: IETF.RFC.`8259`.Value = [
            "/orders": ["parameters": [field("integer")], "post": ["parameters": [field("string")], "responses": [:]]]
        ]
        let body = try Self.converted(["paths": paths])["paths"]?["/orders"]?["post"]?["requestBody"]
        #expect(
            body?["content"]?["application/x-www-form-urlencoded"]?["schema"] == [
                "type": "object", "properties": ["note": ["type": "string"]], "required": ["note"],
            ]
        )
    }

    @Test
    func `a response has a content for each type it is produced in`() throws {
        let responses: IETF.RFC.`8259`.Value = [
            "200": [
                "description": "d", "schema": ["type": "string"], "headers": ["Age": ["type": "integer", "description": "a", "x-kept": 1]],
                "examples": ["text/plain": "one", "text/csv": "two"], "x-response": 3,
            ],
            "404": ["$ref": "#/responses/Missing"], "500": ["schema": ["type": "integer"]], "x-kept": 2,
        ]
        let expected: IETF.RFC.`8259`.Value = [
            "200": [
                "description": "d", "headers": ["Age": ["description": "a", "schema": ["type": "integer"], "x-kept": 1]],
                "content": [
                    "application/json": ["schema": ["type": "string"]],
                    "text/plain": ["schema": ["type": "string"], "example": "one"], "text/csv": ["example": "two"],
                ],
                "x-response": 3,
            ],
            "404": ["$ref": "#/components/responses/Missing"],
            "500": [
                "description": "",
                "content": ["application/json": ["schema": ["type": "integer"]], "text/plain": ["schema": ["type": "integer"]]],
            ],
            "x-kept": 2,
        ]
        let types: IETF.RFC.`8259`.Value = ["application/json", "text/plain"]
        #expect(try Self.operation(["responses": responses], with: ["produces": types])?["responses"] == expected)
        #expect(try Self.operation(["produces": types, "responses": responses])?["responses"] == expected)
        let shared = try Self.converted(["responses": ["Missing": ["description": "m", "schema": ["type": "string"]]]])
        #expect(
            shared["components"] == [
                "responses": ["Missing": ["description": "m", "content": ["application/json": ["schema": ["type": "string"]]]]]
            ]
        )
    }

    @Test(
        arguments: [
            ("implicit", "implicit"), ("password", "password"), ("application", "clientCredentials"), ("accessCode", "authorizationCode"),
        ]
    )
    func `a flow of OAuth 2 takes its later name`(_ flow: String, _ name: String) throws {
        let scheme: IETF.RFC.`8259`.Value = [
            "type": "oauth2", "flow": .string(flow), "authorizationUrl": "https://a.example/a", "tokenUrl": "https://a.example/t",
            "scopes": ["read": "r"], "description": "d",
        ]
        let bare: IETF.RFC.`8259`.Value = ["type": "oauth2", "flow": .string(flow)]
        let schemes = try Self.converted(["securityDefinitions": ["full": scheme, "bare": bare]])["components"]?["securitySchemes"]
        let full: IETF.RFC.`8259`.Value = [
            "authorizationUrl": "https://a.example/a", "tokenUrl": "https://a.example/t", "scopes": ["read": "r"],
        ]
        #expect(schemes?["full"] == ["type": "oauth2", "flows": .object(.init([(key: name, value: full)])), "description": "d"])
        #expect(schemes?["bare"]?["flows"]?[name] == ["scopes": [:]])
    }

    @Test
    func `a scheme of a name and password, and one of a key, keep what they state`() throws {
        let schemes: IETF.RFC.`8259`.Value = [
            "basic": ["type": "basic", "description": "d"], "key": ["type": "apiKey", "name": "k", "in": "header"],
        ]
        #expect(
            try Self.converted(["securityDefinitions": schemes])["components"] == [
                "securitySchemes": [
                    "basic": ["type": "http", "scheme": "basic", "description": "d"],
                    "key": ["type": "apiKey", "name": "k", "in": "header"],
                ]
            ]
        )
    }
}

extension `OpenAPI.2.0 Tests` {

    @Test
    func `a description that breaks Swagger 2.0 is refused with the place`() {
        let place = JSON_Schema.Location(["paths", "/orders", "post"])
        let flow: IETF.RFC.`8259`.Value = ["type": "oauth2", "flow": "none"]
        #expect(throws: OpenAPI.Error.unexpected("1.2", at: .init(["swagger"]))) { try Self.converted(["swagger": "1.2"]) }
        #expect(throws: OpenAPI.Error.unexpected("json", at: .init(["consumes"]))) { try Self.converted(["consumes": "json"]) }
        #expect(throws: OpenAPI.Error.unexpected(1, at: .init(["schemes", "0"]))) { try Self.converted(["schemes": [1]]) }
        #expect(throws: OpenAPI.Error.unexpected(1, at: .init(["definitions"]))) { try Self.converted(["definitions": 1]) }
        #expect(throws: OpenAPI.Error.unexpected(flow, at: .init(["securityDefinitions", "key", "flow"]))) {
            try Self.converted(["securityDefinitions": ["key": flow]])
        }
        #expect(throws: OpenAPI.Error.missing("schema", at: .init(["parameters", "Order"]))) {
            try Self.converted(["parameters": ["Order": ["name": "order", "in": "body"]]])
        }
        #expect(throws: OpenAPI.Error.missing("name", at: .init(["parameters"]))) {
            try Self.operation(["parameters": [["in": "formData", "type": "string"]]])
        }
        #expect(throws: OpenAPI.Error.unexpected(1, at: place.appending("parameters"))) { try Self.operation(["parameters": 1]) }
        #expect(throws: OpenAPI.Error.self) { try Self.converted(["definitions": ["A": ["properties": 1]]]) }
        #expect(throws: OpenAPI.Error.self) { try Self.converted(["definitions": ["A": ["$ref": 1]]]) }
        for target in ["#/parameters/None", "#/definitions/Order"] {
            #expect(throws: OpenAPI.Error.unexpected(.string(target), at: place.appending("parameters"))) {
                try Self.operation(["parameters": [["$ref": .string(target)]]])
            }
        }
    }
}

extension `OpenAPI.2.0 Tests` {

    @Test
    func `the addresses under x-ms-paths stand beside the others, and what only tells them apart is a mark`() throws {
        let get: IETF.RFC.`8259`.Value = ["get": ["responses": ["200": ["description": ""]]]]
        let document = try OpenAPI.Document([
            "swagger": "2.0", "info": ["title": "Shop", "version": "1"],
            "paths": ["/": get],
            "x-ms-paths": [
                "?comp=list": get, "/{box}?comp=lease&_overload=breakLease": get, "/{box}?comp=page&clear": get, "/{box}?_overload=copy": get,
                "/{box}#x-kind=big": get,
            ],
        ])
        #expect(
            document.paths?.items.names
                == ["/", "/?comp=list", "/{box}?comp=lease#breakLease", "/{box}?comp=page#clear", "/{box}#copy", "/{box}#x-kind=big"]
        )
        #expect(document.extensions["x-ms-paths"] == nil)
        #expect(throws: OpenAPI.Error.unexpected("?comp=list", at: .init(["x-ms-paths"]))) {
            try OpenAPI.Document([
                "swagger": "2.0", "info": ["title": "Shop", "version": "1"], "paths": ["/?comp=list": get], "x-ms-paths": ["?comp=list": get],
            ])
        }
    }

    @Test
    func `a parameter that may stand in no log keeps that in its schema`() throws {
        let key: IETF.RFC.`8259`.Value = ["name": "X-Key", "in": "header", "type": "string", "x-sensitive": true]
        let document = try OpenAPI.Document([
            "swagger": "2.0", "info": ["title": "Shop", "version": "1"], "paths": ["/": ["get": ["parameters": [key], "responses": [:]]]],
        ])
        let parameter = try #require(document.paths?.items["/"]?.operations[.get]?.parameters?.first)
        #expect(try document.resolve(parameter, in: \.parameters).schema?.value["x-sensitive"] == true)
    }

    @Test
    func `a parameter that a correction gives a content has no schema beside it`() throws {
        let filter: IETF.RFC.`8259`.Value = ["application/json": ["schema": ["type": "array", "items": ["type": "string"]]]]
        let operation: IETF.RFC.`8259`.Value = [
            "parameters": [["name": "filter", "in": "query", "content": filter]], "responses": ["200": ["description": ""]],
        ]
        let document = try OpenAPI.Document(["swagger": "2.0", "info": ["title": "", "version": ""], "paths": ["/orders": ["get": operation]]])
        let parameter = try document.resolve(try #require(document.paths?.items["/orders"]?.operations[.get]?.parameters?.first), in: \.parameters)

        #expect(parameter.content?["application/json"]?.schema != nil)
        #expect(parameter.schema == nil)
    }

    @Test
    func `the property that x-ms-text names is the element's text`() throws {
        let document = try OpenAPI.Document([
            "swagger": "2.0", "info": ["title": "Shop", "version": "1"], "paths": [:],
            "definitions": [
                "Name": [
                    "type": "object",
                    "properties": ["content": ["type": "string", "xml": ["x-ms-text": true]], "id": ["type": "string", "xml": ["name": "Id", "attribute": true]]],
                ]
            ],
        ])
        let text = try #require(document.components?.schemas?["Name"]).value
        #expect(text["properties"]?["content"]?["xml"] == ["nodeType": "text"])
        #expect(text["properties"]?["id"]?["xml"] == ["name": "Id", "attribute": true])
    }
}

extension `OpenAPI.2.0 Tests` {
    @Test(arguments: ["204", "205"])
    func `a status that carries no content has none though an example stands there`(status: String) throws {
        var swagger = try #require(Self.swagger.object)
        swagger["paths"] = [
            "/notes": ["put": ["responses": [status: ["description": "", "examples": ["application/json": [:]]]]]]
        ]
        let document = try OpenAPI.Document(.object(swagger))
        let replace = try #require(document.paths?.items["/notes"]?.operations[.put])
        let response = try #require(replace.responses?.statuses[status])
        #expect((try document.resolve(response, in: \.responses).content?.names ?? []) == [])
    }
}
