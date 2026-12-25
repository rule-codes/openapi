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
