import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Types.Source Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    private static let other = #"{"title": "Closed", "type": "object", "properties": {"closed": {"type": "string"}}}"#

    private static let schemas = """
        "Rule": {"type": "object", "required": ["id"], "properties": {"id": {"type": "string"}}},
        "Limit": {"type": "object", "required": ["count"], "properties": {"count": {"type": "integer"}}}
        """

    private static func output(_ members: [String], record: OpenAPI.Generator.Record = .init()) throws -> OpenAPI.Generator.Output {
        try Shop.output(
            paths: ##"""
                {"/items": {"get": {"responses": {"200": {"description": "", "content": {"application/json": {
                    "schema": {"$ref": "#/components/schemas/Item"}}}}}}}}
                """##,
            schemas: #"{"Item": {"oneOf": [\#(members.joined(separator: ", "))]}, \#(schemas)}"#,
            record: record
        )
    }

    private static func names(_ members: [String]) throws -> [String] {
        let output = try output(members)
        return (output.record.cases["Shop.Item"] ?? [:]).map(\.element)
    }

    private static func object(_ properties: String, title: String? = nil, required: [String] = []) -> String {
        let title = title.map { #""title": "\#($0)", "# } ?? ""
        return #"{\#(title)"type": "object", "required": \#(required), "properties": {\#(properties)}}"#
    }

    private static func fixed(_ type: String, title: String? = nil) -> String {
        object(#""type": {"type": "string", "enum": ["\#(type)"]}, "id": {"type": "string"}"#, title: title, required: ["type"])
    }
}

extension `OpenAPI.Generator.Types.Source Tests` {

    @Test
    func `a member whose schema the profile renames is named by its new name`() throws {
        let output = try Shop.output(
            paths: ##"""
                {"/items": {"get": {"responses": {"200": {"description": "", "content": {"application/json": {
                    "schema": {"oneOf": [{"$ref": "#/components/schemas/Rule"}, {"$ref": "#/components/schemas/Limit"}]}}}}}}}}
                """##,
            schemas: "{\(Self.schemas)}",
            profile: .init(namespace: "Shop", types: ["Rule": "Policy"])
        )
        #expect(output.record.cases.map(\.element).contains(["Rule": "policy", "Limit": "limit"]))
    }

    @Test
    func `the title of a member comes first, and names its type too`() throws {
        let members = [Self.fixed("a", title: "Text content"), Self.fixed("b", title: "image_content")]
        #expect(try Self.names(members) == ["textContent", "imageContent"])
        let nested = try Self.output(members).record.nested
        #expect(nested.isSuperset(of: ["Shop.Item.TextContent", "Shop.Item.ImageContent"]))
    }

    @Test
    func `the fixed value that tells members apart names those without a title`() throws {
        #expect(try Self.names([Self.fixed("creation"), Self.fixed("non_fast_forward")]) == ["creation", "nonFastForward"])
    }

    @Test
    func `a title that two members have names neither`() throws {
        let members = [Self.fixed("a", title: "Content"), Self.fixed("b", title: "Content")]
        #expect(try Self.names(members) == ["a", "b"])
    }

    @Test
    func `a fixed value that all members have names none`() throws {
        let kind = #""object": {"type": "string", "enum": ["event"]}, "#
        let members = ["paid", "void"].map { Self.object(kind + #""type": {"type": "string", "enum": ["\#($0)"]}"#, required: ["object", "type"]) }
        #expect(try Self.names(members) == ["paid", "void"])
    }

    @Test
    func `the schema a member extends names it`() throws {
        let members = ["Rule", "Limit"].map { name in
            ##"{"allOf": [{"$ref": "#/components/schemas/\##(name)"}, \##(Self.object(#""source": {"type": "string"}"#))]}"##
        }
        #expect(try Self.names(members) == ["rule", "limit"])
    }

    @Test
    func `the property only one member has names it, a required one first`() throws {
        let members = [
            Self.object(#""note": {"type": "string"}, "a": {"type": "string"}, "team_id": {"type": "string"}"#, required: ["team_id"]),
            Self.object(#""note": {"type": "string"}, "user_id": {"type": "string"}"#),
        ]
        #expect(try Self.names(members) == ["teamId", "userId"])
    }

    @Test
    func `members nothing tells apart get a number in the order of the description`() throws {
        let members = ["string", "integer", "boolean"].map { Self.object(#""value": {"type": "\#($0)"}"#) }
        #expect(try Self.names(members) == ["object", "object2", "object3"])
        let titled = ["string", "integer"].map { Self.object(#""value": {"type": "\#($0)"}"#, title: "Sha256") }
        #expect(try Self.names(titled) == ["sha256", "sha256_2"])
    }

    @Test
    func `plain values are named by their kind, and by their title where two are alike`() throws {
        let members = [
            #"{"type": "string", "title": "Name"}"#, #"{"type": "string", "title": "Address"}"#,
            #"{"type": "integer", "title": "Count"}"#,
        ]
        #expect(try Self.names(members) == ["name", "address", "integer"])
    }

    @Test
    func `a title without a letter names nothing`() throws {
        #expect(try Self.names([Self.object(#""a": {"type": "string"}"#, title: "!!!"), Self.object(#""b": {"type": "string"}"#)]) == ["a", "b"])
    }

    @Test
    func `the fixed value with the most words tells members apart, unless the discriminator names another`() throws {
        let members = [("a", "p"), ("b", "q"), ("c", "q")].map { kind, group in
            Self.object(#""group": {"type": "string", "enum": ["\#(group)"]}, "kind": {"type": "string", "enum": ["\#(kind)"]}"#, required: ["kind"])
        }
        #expect(try Self.names(members) == ["a", "b", "c"])
        let output = try Shop.output(
            paths: ##"{"/items": {"get": \##(Shop.operation(reply: ##"{"$ref": "#/components/schemas/Item"}"##))}}"##,
            schemas: #"{"Item": {"oneOf": [\#(members.joined(separator: ", "))], "discriminator": {"propertyName": "group"}}}"#
        )
        #expect((output.record.cases["Shop.Item"] ?? [:]).map(\.element) == ["p", "q", "q2"])
    }

    @Test
    func `the schema that only one member extends names it, else the first it extends`() throws {
        let rule = ##"{"$ref": "#/components/schemas/Rule"}"##
        let limit = ##"{"$ref": "#/components/schemas/Limit"}"##
        let members = [
            #"{"allOf": [\#(rule), \#(limit), \#(Self.object(#""a": {"type": "string"}"#))]}"#, #"{"allOf": [\#(rule), \#(Self.object(#""b": {"type": "string"}"#))]}"#,
        ]
        #expect(try Self.names(members) == ["limit", "rule"])
    }

    @Test
    func `a member does not take the name that another has`() throws {
        let members = [
            ##"{"$ref": "#/components/schemas/Rule"}"##, Self.object(#""b": {"type": "string"}"#, title: "rule"),
            Self.object(#""b": {"type": "string"}, "c": {"type": "string"}"#, title: "Limit"),
        ]
        #expect(try Self.names(members) == ["rule", "rule2", "limit"])
    }

    @Test
    func `of plain values that are alike only those with a title are named by it`() throws {
        let members = [
            #"{"type": "string", "title": "Name"}"#, #"{"type": "string"}"#, #"{"type": "string", "maxLength": 2}"#, #"{"type": "string", "title": "Name", "maxLength": 3}"#,
        ]
        #expect(try Self.names(members) == ["name", "text", "text2", "text3"])
    }

    @Test
    func `a member added at the end changes no other name`() throws {
        let unions = [
            [Self.fixed("a", title: "Open"), Self.fixed("b")],
            [Self.object(#""note": {"type": "string"}, "a": {"type": "string"}"#), Self.object(#""note": {"type": "string"}"#)],
            [Self.object(#""note": {"type": "string"}"#), #"{"type": "string"}"#],
        ]
        let added = [Self.other, Self.object(#""a": {"type": "integer"}"#, title: "Open"), Self.object(#""a": {"type": "integer"}"#), #"{"type": "string", "format": "date"}"#]
        for members in unions {
            let first = try Self.output(members)
            for member in added {
                let second = try Self.output(members + [member], record: first.record)
                #expect(second.record.changes(since: first.record).isEmpty)
                #expect(second.record.cases["Shop.Item"]?.count == members.count + 1)
            }
        }
    }
}

extension `OpenAPI.Generator.Types.Source Tests` {

    @Test
    func `a call told apart by its query says query once in the name of the query's type`() throws {
        let get = { (parameter: String) in #"{"parameters": [\#(parameter)], "responses": {"204": {"description": ""}}}"# }
        let paths = """
            {"/items": {"get": \(get(#"{"name": "limit", "in": "query", "schema": {"type": "integer"}}"#))},
             "/items/{id}": {"get": \(get(#"{"name": "id", "in": "path", "required": true, "schema": {"type": "string"}}"#))}}
            """
        #expect(try Shop.output(paths: paths).record.nested.contains("Shop.API.Items.Request.GetQuery"))
    }
}
