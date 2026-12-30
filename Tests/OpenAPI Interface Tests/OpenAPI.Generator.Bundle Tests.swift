import OpenAPI_Interface
import Path
import Testing

@Suite struct `OpenAPI.Generator.Bundle Tests` {}

extension `OpenAPI.Generator.Bundle Tests` {

    typealias Read = `OpenAPI.Generator.Profile Tests`

    static func bundle(_ files: [Path: String]) throws -> OpenAPI.Generator.Bundle {
        .init(path: "api/shop.json", files: try files.mapValues(Read.value))
    }

    static let common = ##"{"components": {"schemas": {"Item": {"type": "string"}, "Name": {"type": "string"}}}}"##
}

extension `OpenAPI.Generator.Bundle Tests` {

    @Test
    func `the files a description points into are found in lists too, once each, beside its own path`() throws {
        let value = try Read.value(
            ##"""
            {"a": [{"$ref": "../b.json#/x"}, {"$ref": "./b.json#/x"}, {"$ref": "../b.json#/y"}, {"$ref": "../../c.json#/x"}, {"$ref": "../../../d.json#/x"}],
             "b": {"$ref": "#/x"}, "c": {"$ref": "whole.json"}, "d": {"$ref": "https://shop.example/e.json#/x"}, "e": {"$ref": "shop.json#/x"}, "f": {"$ref": "..#/x"}}
            """##
        )

        #expect(OpenAPI.Generator.Bundle.references(of: value, at: "api/shop.json") == ["b.json", "api/b.json", "../c.json", "../../d.json"])
    }

    @Test
    func `components of another file join a description that has none, from lists and by a path to itself`() throws {
        let value = try Read.value(
            ##"{"a": [{"$ref": "common.json#/components/schemas/Item"}, {"$ref": "shop.json#/b"}, {"$ref": "whole.json"}, {"$ref": "gone.json#/x"}, {"$ref": "..#/x"}]}"##
        )
        let joined = try Self.bundle(["api/common.json": Self.common]).joined(value)

        #expect(
            joined
                == (try Read.value(
                    ##"{"a": [{"$ref": "#/components/schemas/Item"}, {"$ref": "#/b"}, {"$ref": "whole.json"}, {"$ref": "gone.json#/x"}, {"$ref": "..#/x"}], "components": {"schemas": {"Item": {"type": "string"}}}}"##
                ))
        )
    }

    @Test
    func `a component that the description has the same is that one`() throws {
        let value = try Read.value(
            ##"{"a": {"$ref": "common.json#/components/schemas/Item"}, "components": {"schemas": {"Item": {"type": "string"}}}}"##
        )

        #expect(try Self.bundle(["api/common.json": Self.common]).joined(value)["components"]?["schemas"] == ["Item": ["type": "string"]])
    }

    @Test(arguments: [
        ##"{"$ref": "common.json#/components/schemas/Gone"}"##,
        ##"{"$ref": "common.json#/components/schemas"}"##,
        ##"{"$ref": "common.json#/definitions/schemas/Item"}"##,
        ##"{"$ref": "common.json#components/components/schemas/Item"}"##,
    ])
    func `a reference that names no component of the file is refused`(reference: String) throws {
        #expect(throws: OpenAPI.Error.self) { try Self.bundle(["api/common.json": Self.common]).joined(try Read.value(reference)) }
    }

    @Test
    func `a component whose name and whose name with the file's are both taken is refused`() throws {
        let value = try Read.value(
            ##"{"a": {"$ref": "common.json#/components/schemas/Item"}, "components": {"schemas": {"Item": {"type": "integer"}, "Item_common": {"type": "number"}}}}"##
        )

        #expect(throws: OpenAPI.Error.self) { try Self.bundle(["api/common.json": Self.common]).joined(value) }
    }
}

extension `OpenAPI.Generator.Bundle Tests` {

    @Test
    func `a description that points into no file is left as it is`() throws {
        let value = try Read.value(##"{"a": [{"$ref": "#/b"}], "b": {"$ref": "whole.json"}}"##)

        #expect(try Self.bundle([:]).joined(value) == value)
    }
}

extension `OpenAPI.Generator.Bundle Tests` {

    @Test
    func `one name in two files is told apart in one section, and not in two`() throws {
        let value = try Read.value(
            ##"{"a": [{"$ref": "one.json#/components/schemas/Item"}, {"$ref": "two.json#/components/schemas/Item"}, {"$ref": "two.json#/components/parameters/Item"}]}"##
        )
        let joined = try Self.bundle([
            "api/one.json": #"{"components": {"schemas": {"Item": {"type": "string"}}}}"#,
            "api/two.json": #"{"components": {"schemas": {"Item": {"type": "integer"}}, "parameters": {"Item": {"name": "item"}}}}"#,
        ]).joined(value)

        #expect(
            joined["components"] == [
                "schemas": ["Item": ["type": "string"], "Item_two": ["type": "integer"]], "parameters": ["Item": ["name": "item"]],
            ]
        )
    }
}

extension `OpenAPI.Generator.Bundle Tests` {

    static let copies: OpenAPI.Map<Path> = ["https://models.example/money.json": "models/money.json"]

    @Test
    func `a file at a web address is read from its copy, and one without a copy is not looked for`() throws {
        let value = try Read.value(
            ##"[{"$ref": "https://models.example/money.json#/Money"}, {"$ref": "https://models.example/gone.json#/Gone"}]"##
        )

        #expect(OpenAPI.Generator.Bundle.references(of: value, at: "api/shop.json", copies: Self.copies) == ["models/money.json"])
        #expect(OpenAPI.Generator.Bundle.references(of: value, at: "api/shop.json") == [])
    }

    @Test
    func `a schema at the root of a file is a schema of the description, with those it refers to`() throws {
        let value = try Read.value(##"{"a": {"$ref": "https://models.example/money.json#/Money"}}"##)
        var bundle = try Self.bundle([
            "models/money.json": ##"{"Money": {"properties": {"unit": {"$ref": "#/Unit"}}}, "Unit": {"type": "string"}}"##
        ])
        bundle.copies = Self.copies

        #expect(
            try bundle.joined(value)
                == (try Read.value(
                    ##"{"a": {"$ref": "#/components/schemas/Money"}, "components": {"schemas": {"Unit": {"type": "string"}, "Money": {"properties": {"unit": {"$ref": "#/components/schemas/Unit"}}}}}}"##
                ))
        )
    }

    @Test(arguments: ["Gone", ""])
    func `a schema that the copy does not hold is refused`(name: String) throws {
        var bundle = try Self.bundle(["models/money.json": #"{"Money": {"type": "string"}}"#])
        bundle.copies = Self.copies

        #expect(throws: OpenAPI.Error.self) {
            try bundle.joined(try Read.value(##"{"$ref": "https://models.example/money.json#/\##(name)"}"##))
        }
    }
}
