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
