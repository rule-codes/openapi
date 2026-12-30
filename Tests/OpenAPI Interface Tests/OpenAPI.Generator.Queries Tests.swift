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
    func `the profile states the format of one field of a type and of an input, and refuses a field the type has not`() throws {
        let schema = "type Query { a(new: New): Code same: Code } type Code { id: ID! code: ID codes: [ID!]! open: Int } input New { code: ID id: ID }"
        let type = #", "formatTypes": {"gtin": {"type": "GS1.GTIN", "module": "GS1", "json": "GS1_JSON", "form": "GS1_Form"}}"#
        let types = try Self.output(schema, profile: type + #", "formats": {"Code": {"code": "gtin", "codes": "gtin"}, "New": {"code": "gtin"}}"#).types
        #expect(types["Types.Code"]?.contains("public var code: GraphQL.Choice<Shop.Code, Coder::Coder.Text<GS1.GTIN>?>") == true)
        #expect(types["Types.Code"]?.contains("public var codes: GraphQL.Choice<Shop.Code, [Coder::Coder.Text<GS1.GTIN>]>") == true)
        #expect(types["Types.Code"]?.contains("public var id: GraphQL.Choice<Shop.Code, String>") == true)
        #expect(types["Types.Code"]?.contains("import GS1_JSON\n") == true)
        #expect(types["Types.New"]?.contains("public var code: Coder::Coder.Text<GS1.GTIN>?\n") == true)
        let refusals = try Self.refusals { try Self.output(schema, profile: type + #", "formats": {"Code": {"none": "gtin", "open": "gtin"}}"#) }
        #expect(refusals.count == 2)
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

extension `OpenAPI.Generator.Queries Tests` {

    static let whole = #"""
        "The shop." schema { query: Query mutation: Mutation }
        "Ways." enum Color { "Deep." RED BLUE @deprecated }
        input New { color: Color! = RED tags: [String!]! lists: [[Int]] ratio: Float gift: Boolean other: New spot: Place }
        input Choice @oneOf { id: ID name: String }
        input Lone @oneOf { id: ID }
        interface Node { id: ID! }
        interface Named implements Node { id: ID! name: String }
        type Item implements Node & Named { id: ID! name: String @deprecated color: Color all: [Item!]! some: [[Item]] one: Item! spot: Place! }
        type Bill { id: ID! }
        union Found = Item | Bill
        scalar Place
        type Query { found: [Found] items(new: New, choice: Choice, lone: Lone, colors: [Color!]): [Item!]! }
        type Mutation { add(new: New!): Item }
        """#

    static let place = #", "scalars": {"Place": {"type": "object", "properties": {"x": {"type": "number"}}}}"#

    @Test
    func `a field that gives objects is of the lists and the absences its type states`() throws {
        let text = try #require(try Self.output(Self.whole, graphql: Self.place).types["Types.Item"])
        let choose = "@GraphQL.Builder<Shop.Item> _ choose: (GraphQL.Fields<Shop.Item>) -> GraphQL.Choice<Shop.Item, Value>"
        for (name, type, reading) in [("all", "[Value]", ".list"), ("some", "[[Value?]?]?", ".optional.list.optional.list.optional"), ("one", "Value", "")] {
            #expect(
                text.contains(
                    """
                        public func \(name)<Value>(\(choose)) -> GraphQL.Choice<Shop.Item, \(type)> {
                            .init("\(name)", choosing: choose(.init())) { $0\(reading) }
                        }

                    """
                )
            )
        }
        #expect(text.contains("    @available(*, deprecated, message: \"No longer supported\")\n    public var name: GraphQL.Choice<Shop.Item, String?>"))
        #expect(text.contains("public var color: GraphQL.Choice<Shop.Item, Shop.Color?>"))
        #expect(text.contains("public var spot: GraphQL.Choice<Shop.Item, Shop.Place>"))
    }

    @Test
    func `a union and an interface are asked for each type they may be`() throws {
        let types = try Self.output(Self.whole, graphql: Self.place).types
        let on = { (type: String, holder: String) in
            "    public func on<Value>(_: Shop.\(type).Type, @GraphQL.Builder<Shop.\(type)> _ choose: (GraphQL.Fields<Shop.\(type)>) -> "
                + "GraphQL.Choice<Shop.\(type), Value>) -> GraphQL.Choice<Shop.\(holder), Value?> {\n        .init(on: \"\(type)\", choose(.init()))\n    }\n"
        }

        #expect(types["Types.Found"]?.contains(on("Item", "Found") + "\n" + on("Bill", "Found")) == true)
        #expect(types["Types.Node"]?.contains(on("Item", "Node")) == true)
        #expect(types["Types.Item"]?.contains("func on<") == false)
        #expect(try Self.output("type Query { a: Int } type Empty").types["Types.Empty"] == "extension Shop {\n    public enum Empty {}\n}\n")
    }

    @Test
    func `an input is a value of its members, and one that holds exactly one is their union`() throws {
        let output = try Self.output(Self.whole, graphql: Self.place)
        let members = [
            "tags: [String]", "color: Shop.Color?", "lists: [[Int32?]?]?", "ratio: Double?", "gift: Bool?", "other: Shop.Indirect<Shop.New>?", "spot: Shop.Place?",
        ]

        #expect(output.types["Types.New"]?.contains(members.map { "        public var \($0)\n" }.joined()) == true)
        #expect(output.types["Types.Choice"]?.contains("        indirect case id(Shop.Choice.Id)\n        indirect case name(Shop.Choice.Name)\n") == true)
        #expect(output.types["Types.Lone"]?.contains("public struct Lone") == true)
        #expect(output.types["Types.Color"]?.contains("        case red\n        case blue\n        case other(String)\n") == true)
        #expect(output.contracts["Path.Mutation"]?.contains("public func add<Value>(new: Shop.New, @GraphQL.Builder<Shop.Item>") == true)
    }

    @Test
    func `the documentation says what each type is`() throws {
        let text = try #require(try Self.output(Self.whole, graphql: Self.place).documentation)

        for said in [
            "are the vendor's.\n\nThe shop.\n\n## Queries\n", "### `Color`\n\nAn enumeration.\n\nWays.\n\n- `RED`. Deep.\n- `BLUE`. Deprecated.\n",
            "### `New`\n\nAn input.\n\n- `color`: `Color!`, `RED` where it is left out\n",
            "### `Lone`\n\nAn input that holds exactly one of these.\n\nDirective: `@oneOf`.\n\n- `id`: `ID`\n", "### `Node`\n\nAn interface.\n",
            "### `Named`\n\nAn interface that is also `Node`.\n", "### `Item`\n\nA type that is also `Node`, `Named`.\n", "### `Found`\n\nOne of `Item`, `Bill`.\n",
            "### `Place`\n\nA scalar.\n",
        ] { #expect(text.contains(said), "\(said)") }
    }

    @Test
    func `queries stand alone where the description has neither paths nor schemas`() throws {
        let output = try OpenAPI.Generator(
            try OpenAPI.Document(["openapi": "3.1.0", "info": ["title": "Shop", "version": "1"]]),
            profile: try .init(["namespace": "Shop", "graphql": ["schema": "schema.graphqls", "path": "/graphql"]]),
            schema: try GraphQL.Schema(try GraphQL.Document("type Query { a: Int }"))
        ).output()

        #expect(output.record.calls["query a"] == "query.a()")
    }

    @Test
    func `a path for queries outside the root of the profile is refused`() throws {
        let refusals = try Self.refusals { try Self.output("type Query { a: Int }", profile: #", "root": "/v1""#) }

        #expect(refusals == ["graphql POST /graphql: nothing the generator writes has this entry"])
    }
}

extension `OpenAPI.Generator.Queries Tests` {

    @Test
    func `the documentation of a schema has its parts in order`() throws {
        let output = try Self.output(
            "directive @scope(name: String!) on FIELD_DEFINITION type Query { a: Int c(b: Int): Int } type Mutation { d(e: Int): Int } type Subscription { f: Int }"
        )

        #expect(
            output.documentation == """
                # Shop over GraphQL

                Written by the generator from the vendor's schema. The descriptions and the directives are the vendor's.

                ## Directives

                - `@scope`
                  - `name`: `String!`

                ## Queries

                ### `query.a()`

                Gives `Int`.

                ### `query.c(b:)`

                Gives `Int`.

                - `b`: `Int`

                ## Mutations

                ### `mutation.d(e:)`

                Gives `Int`.

                - `e`: `Int`

                ## Types

                ## Left out

                - subscription f: a subscription needs a connection that stays open.

                """
        )
        #expect(try Self.output("type Query { a: Int }").documentation?.contains("Left out") == false)
    }

    @Test
    func `two enumerations of one input are each their own type`() throws {
        let text = try Self.output("enum Color { RED BLUE } enum Size { BIG SMALL } input New { color: Color size: Size } type Query { a(new: New): Int }").types["Types.New"]

        #expect(text?.contains("        public var color: Shop.Color?\n        public var size: Shop.Size?\n") == true)
    }

    @Test
    func `a type with the name of the namespace takes another`() throws {
        #expect(try Self.output("type Query { shop: Shop } type Shop { id: ID! }").types["Types.ShopValue"]?.contains("public enum ShopValue {}") == true)
    }

    @Test
    func `the profile names a field and an argument, and two arguments of one name are told apart`() throws {
        let schema = "type Query { some_field(some_input: Int, a_b: Int, aB: Int): Int }"
        let text = try Self.output(schema, profile: #", "properties": {"some_field": "field", "some_input": "input"}"#).types["Types.Query"]

        #expect(text?.contains("public func field(input: Int32? = nil, aB: Int32? = nil, aB2: Int32? = nil)") == true)
    }

    @Test
    func `the profile names a type of the schema`() throws {
        let types = try Self.output("type Query { a: Int }", profile: #", "types": {"Query": "Root"}"#).types

        #expect(types["Types.Root"]?.contains("GraphQL.Choice<Shop.Root, Int32?>") == true)
    }
}
