import GraphQL
import Testing

@testable import OpenAPI_Interface

@Suite struct `OpenAPI.Generator.Queries Tests` {}

extension `OpenAPI.Generator.Queries Tests` {

    static func output(
        _ schema: String,
        graphql: String = "",
        paths: String = "{}",
        schemas: String = "{}",
        profile: String = "",
        record: OpenAPI.Generator.Record = .init()
    ) throws -> OpenAPI.Generator.Output {
        let read = { (text: String) in try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) }) }
        let document = #"{"openapi": "3.1.0", "info": {"title": "Shop", "version": "1"}, "paths": \#(paths), "components": {"schemas": \#(schemas)}}"#
        let stated = #"{"namespace": "Shop"\#(profile), "graphql": {"schema": "schema.graphqls", "path": "/graphql"\#(graphql)}}"#
        return try OpenAPI.Generator(
            try OpenAPI.Document(try read(document)),
            profile: try .init(try read(stated)),
            record: record,
            schema: try GraphQL.Schema(try GraphQL.Document(schema))
        ).output()
    }

    static func refusals(_ body: () throws -> OpenAPI.Generator.Output) throws -> [String] {
        do {
            _ = try body()
            return []
        } catch OpenAPI.Generator.Error.profile(let refusals) {
            return refusals.map(\.description)
        }
    }
}

extension `OpenAPI.Generator.Queries Tests` {

    @Test
    func `a scalar the profile does not state is a JSON value, and one it states is of the type of its format`() throws {
        let schema = "type Query { a: Barcode! b: Barcode c(d: [Barcode!]!): Int } scalar Barcode"
        let open = try Self.output(schema).types["Types.Query"]
        #expect(open?.contains(#"public var a: GraphQL.Choice<Shop.Query, JSON> { .init("a") }"#) == true)
        #expect(open?.contains("public func c(d: [JSON]) -> GraphQL.Choice<Shop.Query, Int32?>") == true)
        let type = #", "formatTypes": {"gtin": {"type": "GS1.GTIN", "module": "GS1", "json": "GS1_JSON", "form": "GS1_Form"}}"#
        let stated = try Self.output(schema, graphql: #", "scalars": {"Barcode": {"type": "string", "format": "gtin"}}"#, profile: type).types["Types.Query"]
        #expect(stated?.contains("public var b: GraphQL.Choice<Shop.Query, Coder::Coder.Text<GS1.GTIN>?>") == true)
        #expect(stated?.contains("public import GS1\n") == true)
        #expect(stated?.contains("import GS1_JSON\n") == true)
    }

    @Test
    func `a scalar the schema has not is refused, as is a member the profile does not know`() throws {
        let schema = "type Query { a: Int }"
        let unknown = try Self.refusals { try Self.output(schema, graphql: #", "scalars": {"Date": {"type": "string"}, "Query": {}}"#) }
        #expect(unknown == ["graphql scalars Date: nothing the generator writes has this entry", "graphql scalars Query: nothing the generator writes has this entry"])
        #expect(throws: OpenAPI.Error.self) { try Self.output(schema, graphql: #", "scalar": {}"#) }
    }

    @Test
    func `two fields of one Swift name are told apart, and a recorded one keeps its name`() throws {
        let first = try Self.output("type Query { some_name: Int someName: Int }")
        #expect(first.types["Types.Query"]?.contains(#"public var someName2: GraphQL.Choice<Shop.Query, Int32?> { .init("some_name") }"#) == true)
        #expect(first.record.calls["query someName"] == "query.someName()")
        #expect(first.record.calls["query some_name"] == "query.someName2()")
        let earlier = try Self.output("type Query { some_name: Int }").record
        let later = try Self.output("type Query { some_name: Int someName: Int }", record: earlier)
        #expect(later.record.changes(since: earlier).isEmpty)
        #expect(later.record.calls["query someName"] == "query.someName2()")
    }

    @Test
    func `a type and a step that the description has too keep apart from it`() throws {
        let operation = ##"{"responses": {"200": {"description": "", "content": {"application/json": {"schema": {"$ref": "#/components/schemas/Item"}}}}}}"##
        let output = try Self.output(
            "type Query { item: Item } type Item { id: ID! }",
            paths: #"{"/query": {"get": \#(operation)}}"#,
            schemas: #"{"Item": {"type": "object", "properties": {"id": {"type": "string"}}}}"#
        )
        #expect(output.types["Types.Item"]?.contains("struct Item") == true)
        #expect(output.types["Types.ItemGraphQL"]?.contains("enum ItemGraphQL {}") == true)
        #expect(output.contracts["Path.GraphQuery"]?.contains("public var graphQuery: Shop.Path.GraphQuery") == true)
        #expect(output.contracts["Path.Query"]?.contains("Shop.Item") == true)
    }

    @Test
    func `an argument named as the choice, or as self, is told apart from it`() throws {
        let text = try Self.output("type Query { a(choose: Int, self: ID!): Query }").types["Types.Query"]
        #expect(text?.contains("public func a<Value>(choose2: Int32? = nil, self _self: String, @GraphQL.Builder<Shop.Query> _ choose:") == true)
        #expect(text?.contains(#".init("self", .required(.named("ID")), _self)"#) == true)
    }

    @Test
    func `the vendor's words and directives are in the documentation, and a subscription is named as left out`() throws {
        let output = try Self.output(
            #"""
            "Who may ask." directive @scope(name: String!) on FIELD_DEFINITION
            type Query { "One.\nTwo." a("How many." b: Int = 3 @scope(name: "x")): Int @scope(name: "read") @deprecated(reason: "Old.") }
            type Subscription { c: Int }
            """#
        )
        let text = try #require(output.documentation)
        #expect(text.contains("- `@scope`. Who may ask.\n  - `name`: `String!`\n"))
        #expect(text.contains("### `query.a(b:)`\n\nGives `Int`.\n\nOne.\nTwo.\n\nDirective: `@scope(name: \"read\")`.\n\nDeprecated: Old.\n"))
        #expect(text.contains("- `b`: `Int`, `3` where it is left out. How many. Directive: `@scope(name: \"x\")`.\n"))
        #expect(output.unread.names == ["subscription c"])
        #expect(output.contracts["Path.Query"]?.contains(#"@available(*, deprecated, message: "Old.")"#) == true)
    }

    @Test
    func `coverage misses a query the sources do not have`() throws {
        let output = try Self.output("type Query { a: Int b(c: Int): Int }")
        let sources = output.modules().flatMap { $0.files.map(\.element) }
        #expect(OpenAPI.Generator.Coverage(output, sources: sources).isComplete)
        let without = sources.map { $0.replacing(#".b(c: c), named: "b""#, with: #".a, named: "b""#) }
        #expect(OpenAPI.Generator.Coverage(output, sources: without).missing == ["query b"])
    }
}
