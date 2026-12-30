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
    func `what stands at the root of a file is a parameter where it says so, and else a schema`() throws {
        let files: [Path: String] = ["api/common.json": ##"{"X-Trace": {"name": "X-Trace", "in": "header", "schema": {"$ref": "#/Trace"}}, "Trace": {"type": "string"}}"##]
        let value = try Read.value(##"{"a": [{"$ref": "common.json#/X-Trace"}, {"$ref": "common.json#/X-Trace"}]}"##)

        #expect(
            try Self.bundle(files).joined(value)
                == (try Read.value(
                    ##"""
                    {"a": [{"$ref": "#/components/parameters/X-Trace"}, {"$ref": "#/components/parameters/X-Trace"}],
                     "components": {"schemas": {"Trace": {"type": "string"}},
                                    "parameters": {"X-Trace": {"name": "X-Trace", "in": "header", "schema": {"$ref": "#/components/schemas/Trace"}}}}}
                    """##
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
    func `a component whose name and whose names with the file's are all taken is refused`() throws {
        let value = try Read.value(
            ##"{"a": {"$ref": "common.json#/components/schemas/Item"}, "components": {"schemas": {"Item": {"type": "integer"}, "Item_common": {"type": "number"}, "Item_api_common": {"type": "boolean"}}}}"##
        )

        #expect(throws: OpenAPI.Error.self) { try Self.bundle(["api/common.json": Self.common]).joined(value) }
    }

    @Test
    func `two files of one name in two folders keep their schemas of one name apart`() throws {
        let value = try Read.value(
            ##"{"a": {"$ref": "tea/order.json#/components/schemas/Item"}, "b": {"$ref": "milk/order.json#/components/schemas/Item"}, "c": {"$ref": "rice/order.json#/components/schemas/Item"}}"##
        )
        let files: [Path: String] = [
            "api/tea/order.json": ##"{"components": {"schemas": {"Item": {"type": "string"}}}}"##,
            "api/milk/order.json": ##"{"components": {"schemas": {"Item": {"type": "integer"}}}}"##,
            "api/rice/order.json": ##"{"components": {"schemas": {"Item": {"type": "boolean"}}}}"##,
        ]
        let joined = try Self.bundle(files).joined(value)

        #expect(
            joined["components"]?["schemas"]
                == ["Item": ["type": "string"], "Item_order": ["type": "integer"], "Item_rice_order": ["type": "boolean"]]
        )
        #expect(joined["c"] == ["$ref": "#/components/schemas/Item_rice_order"])
    }

    @Test
    func `a schema of a referred file takes the name that renames states for it`() throws {
        let value = try Read.value(##"{"a": {"$ref": "common.json#/components/schemas/Item"}}"##)
        var bundle = try Self.bundle(["api/common.json": Self.common])
        bundle.renames = ["api/common.json": ["Item": "Ware"]]
        let joined = try bundle.joined(value)

        #expect(joined["a"] == ["$ref": "#/components/schemas/Ware"])
        #expect(joined["components"]?["schemas"] == ["Ware": ["type": "string"]])
    }
}
