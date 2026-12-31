import Testing

@testable import OpenAPI_Interface

@Suite struct `OpenAPI.Generator.Layout Tests` {}

extension `OpenAPI.Generator.Layout Tests` {

    @Test(arguments: [
        ("    func a(b: C) {}", "    func a(b: C) {}"),
        (
            #"["aaaaaaaaaaaaaaaaaaaaaaaaaa", "bbbbbbbbbbbbbbbbbbbbbbbbbb"]"#,
            #"""
            [
                "aaaaaaaaaaaaaaaaaaaaaaaaaa",
                "bbbbbbbbbbbbbbbbbbbbbbbbbb",
            ]
            """#
        ),
        (
            "public func create(name: String, tags: [String: String]) async throws(F) -> R { try await contract.create(name: name, tags: tags) }",
            """
            public func create(
                name: String,
                tags: [String: String]
            ) async throws(F) -> R {
                try await contract.create(name: name, tags: tags)
            }
            """
        ),
        (
            "public func get(id: String, by: String) async throws(Shop.Customer.Feedback.Failure) -> Reply {",
            """
            public func get(
                id: String,
                by: String
            ) async throws(Shop.Customer.Feedback.Failure) -> Reply {
            """
        ),
        (
            #"if json.isObject && Shop.has(json, ["first, (one)", "second \"[two]\"", "third, and last"]) {"#,
            #"""
            if json.isObject
                && Shop.has(
                    json,
                    [
                        "first, (one)",
                        "second \"[two]\"",
                        "third, and last",
                    ]
                )
            {
            """#
        ),
        (
            #"&& (json["event"] == .string("labeled") || json["event"] == .string("gone"))"#,
            #"""
            && (json["event"] == .string("labeled")
                || json["event"] == .string("gone"))
            """#
        ),
        (
            "public var rulesets: GitHub.RepositoryRuleDetailed.Object.SourceType?",
            """
            public var rulesets:
                GitHub.RepositoryRuleDetailed.Object.SourceType?
            """
        ),
        (
            """
            case .zero: nil
            case .first(let value): try Shop.First.coder.parse(json: json, value)
            case .second: nil
            """,
            """
            case .zero: nil

            case .first(let value):
                try Shop.First.coder.parse(json: json, value)

            case .second: nil
            """
        ),
        (
            #"case currentPeriodAutomaticSettings = "current_period.automatic_settings""#,
            #"""
            case currentPeriodAutomaticSettings =
                "current_period.automatic_settings"
            """#
        ),
        (
            "writing: { (value: Shop.Reply, status: Status) throws(Failure) in",
            """
            writing: {
                (value: Shop.Reply, status: Status) throws(Failure) in
            """
        ),
    ])
    func `a line that reaches the width is broken where the formatter breaks it`(line: String, written: String) {
        #expect(OpenAPI.Generator.Layout(width: 60).text(line) == written)
    }

    @Test
    func `a call whose name alone is too long breaks before its last member`() {
        let text = """
            return .one(
                try Aaaaaaaaaaaaaaa.Bbbbbbbbbbbbbbbbbbbb.coder.parse(
                    json: json
                )
            )
            """
        let written = """
            return .one(
                try Aaaaaaaaaaaaaaa.Bbbbbbbbbbbbbbbbbbbb.coder
                    .parse(
                        json: json
                    )
            )
            """

        #expect(OpenAPI.Generator.Layout(width: 56).text(text) == written)
    }

    @Test
    func `a long call on one line breaks its name as well as its arguments`() {
        let written = """
            try Aaaaaaaaaaaaaaa.Bbbbbbbbbbbbbbbbbbbbbbbbbbbbb.coder
                .parse(
                    json: json
                )
            """

        #expect(OpenAPI.Generator.Layout(width: 56).text("try Aaaaaaaaaaaaaaa.Bbbbbbbbbbbbbbbbbbbbbbbbbbbbb.coder.parse(json: json)") == written)
    }
}

extension `OpenAPI.Generator.Layout Tests` {

    @Test(arguments: [
        (
            "public var \(String(repeating: "a", count: 30)): Shop.Order.State {",
            "public var \(String(repeating: "a", count: 30)): Shop.Order.State\n{"
        ),
        (
            "public var reply: HTTP.Reply.Answer<HTTP.Reply.JSON<Shop.Order>, Shop.Failure.Refusal> {",
            """
            public var reply:
                HTTP.Reply.Answer<
                    HTTP.Reply.JSON<Shop.Order>,
                    Shop.Failure.Refusal
                >
            {
            """
        ),
        (
            ") async throws(Shop.Failure) -> GraphQL.Reply<Shop.Item.Choice.Value> {",
            """
            ) async throws(Shop.Failure)
                -> GraphQL.Reply<Shop.Item.Choice.Value>
            {
            """
        ),
        (
            "public static func make() -> GraphQL.Reply<Shop.Item.Choice.Value>",
            """
            public static func make()
                -> GraphQL.Reply<Shop.Item.Choice.Value>
            """
        ),
        (
            "public static func make(a: Int) -> GraphQL.Reply<Shop.Item.Choice.Value> {",
            """
            public static func make(
                a: Int
            ) -> GraphQL.Reply<Shop.Item.Choice.Value> {
            """
        ),
        (
            "let isGiven = aaaaaaaaaaaaaaaaaaaaaaaa && bbbbbbbbbbbbbbbbbbbbbbbbbbbbb",
            """
            let isGiven = aaaaaaaaaaaaaaaaaaaaaaaa
                && bbbbbbbbbbbbbbbbbbbbbbbbbbbbb
            """
        ),
        (
            "let aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa = bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb",
            "let aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa = bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
        ),
        (
            "public func \(String(repeating: "a", count: 60))(b: Int)",
            "public func \(String(repeating: "a", count: 60))(\n    b: Int\n)"
        ),
        (
            "public var aaaaaaaaaaaaaaaaaaaaaaaaa: (Shop.Order, Shop.Item) -> Void",
            "public var aaaaaaaaaaaaaaaaaaaaaaaaa: (\n    Shop.Order,\n    Shop.Item\n) -> Void"
        ),
        ("public func \(String(repeating: "a", count: 60))()", "public func \(String(repeating: "a", count: 60))()"),
        ("aaaaaaaaaaaaaaaaaaaaaaaaaaaaa(bbbbbbbbbbbbbbbbbbbbbbb, ccccccccc", "aaaaaaaaaaaaaaaaaaaaaaaaaaaaa(bbbbbbbbbbbbbbbbbbbbbbb, ccccccccc"),
    ])
    func `a result, a condition and a type are broken where they stand, and what holds no list is left whole`(line: String, written: String) {
        #expect(OpenAPI.Generator.Layout(width: 60).text(line) == written)
    }

    @Test
    func `a line of exactly the width stays, unless it closes a block or a list`() {
        let layout = OpenAPI.Generator.Layout(width: 20)

        #expect(layout.text("aaaaaaaaaaa(bbb, cc)") == "aaaaaaaaaaa(bbb, cc)")
        #expect(layout.text("aaaaaaaaaaaa(bbb, cc)") == "aaaaaaaaaaaa(\n    bbb,\n    cc\n)")
        #expect(layout.text("aaaaaaaaaaaa { bbb }") == "aaaaaaaaaaaa {\n    bbb\n}")
        #expect(layout.text("[aaaaaaaaaaaaa, bbb]") == "[\n    aaaaaaaaaaaaa,\n    bbb,\n]")
        #expect(layout.text("aaaaaaaaaaa { bbb }") == "aaaaaaaaaaa { bbb }")
    }
}

extension `OpenAPI.Generator.Layout Tests` {

    @Test
    func `a name of exactly the width is not broken`() {
        let layout = OpenAPI.Generator.Layout(width: 20)

        #expect(layout.text("aaaaaaaaaa.bbbbbbbb(") == "aaaaaaaaaa.bbbbbbbb(")
        #expect(layout.text("aaaaaaaaaaa.bbbbbbbb(") == "aaaaaaaaaaa\n    .bbbbbbbb(")
    }

    @Test
    func `the name of a type that is wider than a line is broken before its last word`() {
        let layout = OpenAPI.Generator.Layout(width: 20)

        #expect(layout.text("a: Aaaaaaaa.Bbbbbbbbbb,") == "a:\n    Aaaaaaaa\n    .Bbbbbbbbbb,")
        #expect(layout.text("a: [Aaaaaaaa.Bbbbbbbbb]? = nil") == "a:\n    [Aaaaaaaa\n    .Bbbbbbbbb]? = nil")
        #expect(layout.text("a: [Aaaaaa.Bbbbb]? = nil") == "a:\n    [\n        Aaaaaa.Bbbbb\n    ]? = nil")
    }
}
