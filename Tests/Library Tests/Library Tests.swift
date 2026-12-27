#if Compiled
    import Byte
    import File_System
    import GraphQL
    import GraphQL_Interface
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import IETF_RFC_8259
    import IETF_RFC_9110
    import JSON
    import Library
    import Testing

    @testable import OpenAPI_Interface

    @Suite struct `Library Tests` {}

    extension `Library Tests` {

        static let folder = #filePath.split(omittingEmptySubsequences: false, whereSeparator: { $0 == "/" || $0 == "\\" }).dropLast(2).joined(separator: "/")

        static func text(_ path: String) throws -> String? {
            try File(File.Path("\(folder)/\(path)")).read.existing().map { String(decoding: $0.map(\.underlying), as: UTF8.self) }
        }
    }

    extension `Library Tests` {

        @Test
        func `the code compiled here is what the generator writes, indented under the condition`() throws {
            let value = try IETF.RFC.`8259`.Decode.parse(try #require(try Self.text("Fixtures/Library/profile.json")).utf8.map { Byte($0) })
            let schema = try GraphQL.Schema(try GraphQL.Document(try #require(try Self.text("Fixtures/Library/schema.graphqls"))))
            let empty = try IETF.RFC.`8259`.Decode.parse(#"{"openapi": "3.1.0", "info": {"title": "", "version": ""}, "paths": {}}"#.utf8.map { Byte($0) })
            let generator = OpenAPI.Generator(try OpenAPI.Document(empty), profile: try .init(value), schema: schema)
            let output = try generator.output()
            for module in output.modules() {
                for (name, text) in module.files {
                    let lines = text.split(separator: "\n", omittingEmptySubsequences: false).dropLast()
                    let indented = lines.map { $0.isEmpty ? "\n" : "    \($0)\n" }.joined()
                    let written = OpenAPI.Generator.Layout().text("#if Compiled\n" + indented + "#endif\n")
                    #expect(try Self.text("\(module.name)/Generated/Library.\(name).swift") == written, "\(module.name), \(name)")
                }
            }
            #expect(try Self.text("Fixtures/Library/graphql.md") == output.documentation)
        }
    }
#endif
