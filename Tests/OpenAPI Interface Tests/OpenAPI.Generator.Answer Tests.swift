import Testing

@testable import OpenAPI_Interface

@Suite struct `OpenAPI.Generator.Answer Tests` {}

extension `OpenAPI.Generator.Answer Tests` {

    static let order = ##""content": {"application/json": {"schema": {"$ref": "#/components/schemas/Order"}}}"##

    static let note =
        #""content": {"application/json": {"schema": {"type": "object", "properties": {"note": {"type": "string"}}}}}"#

    static func status(_ code: String, _ content: String = "", headers: [String] = []) -> String {
        let headers = headers.isEmpty ? "" : #""headers": {\#(headers.joined(separator: ", "))}"#
        let parts = [#""description": """#, content, headers].filter { !$0.isEmpty }
        return #""\#(code)": {\#(parts.joined(separator: ", "))}"#
    }

    static func header(_ name: String, required: Bool = false, _ schema: String = #"{"type": "string"}"#) -> String {
        #""\#(name)": {"required": \#(required), "schema": \#(schema)}"#
    }

    static func output(_ statuses: String..., omitted: [String] = []) throws -> OpenAPI.Generator.Output {
        try `OpenAPI Interface Tests`.output(
            paths: #"{"/order": {"get": {"responses": {\#(statuses.joined(separator: ", "))}}}}"#,
            schemas: #"{"Order": {"type": "object", "properties": {"id": {"type": "string"}}}}"#,
            profile: .init(namespace: "Shop", omitted: omitted)
        )
    }

    static func text(_ output: OpenAPI.Generator.Output) -> String {
        (output.types.map(\.element) + output.contracts.map(\.element)).joined()
    }
}

extension `OpenAPI.Generator.Answer Tests` {

    @Test
    func `a reply without headers and with one status is its body`() throws {
        let output = try Self.output(Self.status("200", Self.order))
        let text = Self.text(output)
        #expect(text.contains("func get() async throws(Shop.Failure) -> Shop.Order\n"))
        #expect(!text.contains("HTTP.Reply."))
        #expect(!text.contains("getReply"))
    }

    @Test(arguments: [true, false])
    func `a success that may hold an error is asked for its refusal first, where the description says so`(isStated: Bool) throws {
        let output = try `OpenAPI Interface Tests`.output(
            paths: #"{"/order": {"put": {"x-refused-success": \#(isStated), "responses": {\#(Self.status("200", Self.order))}}}}"#,
            schemas: #"{"Order": {"type": "object", "properties": {"id": {"type": "string"}}}}"#
        )
        #expect(Self.text(output).contains(".init(HTTP.Reply.JSON(Shop.Order.coder), or: Shop.Failure.Refusal(withinSuccess: true))") == isStated)
        #expect(Self.text(output).contains("public import HTTP_Router_JSON\n"))
    }

    @Test
    func `a reply that may be null is optional, and an open value holds null itself`() throws {
        let string = try Self.output(Self.status("200", #""content": {"application/json": {"schema": {"type": ["string", "null"]}}}"#))
        #expect(Self.text(string).contains("func get() async throws(Shop.Failure) -> String?\n"))

        let open = try Self.output(Self.status("200", #""content": {"application/json": {"schema": {}}}"#))
        #expect(Self.text(open).contains("func get() async throws(Shop.Failure) -> JSON\n"))
    }

    @Test
    func `the call gives the body, and its reply also the headers`() throws {
        let headers = [
            Self.header("Link"), Self.header("X-Remaining", required: true, #"{"type": "integer"}"#),
            Self.header("Content-Type"),
        ]
        let output = try Self.output(Self.status("200", Self.order, headers: headers))
        let text = Self.text(output)
        let message = "HTTP.Reply.Message<Shop.API.Order.Reply.GetHeaders, Shop.Order>"

        #expect(output.record.operations["GET /order"] == "order.get()")
        #expect(output.record.calls["GET /order"] == "order.get")
        #expect(text.contains("func get() async throws(Shop.Failure) -> \(message)\n"))
        #expect(
            text.contains(
                "public func get() async throws(Shop.Failure) -> Shop.Order { try await self.contract.order.get().body }"
            )
        )
        #expect(
            text.contains("public func getReply() async throws(Shop.Failure) -> \(message) { try await self.contract.order.get() }")
        )
        #expect(text.contains("public var link: String?\n"))
        #expect(text.contains("public var xRemaining: Int64\n"))
        #expect(output.replied["GET /order"] == ["Link", "X-Remaining"])
    }

    @Test(arguments: [
        (##""content": {"*/*": {"schema": {"type": "string", "format": "binary"}}}"##, "[Byte]"), ("", "HTTP.Reply.Nothing"),
    ])
    func `a reply whose media type the description leaves open gives it as a header`(content: String, body: String) throws {
        let output = try Self.output(Self.status("200", content, headers: [Self.header("Content-Type")]))
        let text = Self.text(output)
        #expect(text.contains("-> HTTP.Reply.Message<Shop.API.Order.Reply.GetHeaders, \(body)>"))
        #expect(text.contains("public var contentType: String?\n"))
        #expect(output.replied["GET /order"] == ["Content-Type"])
    }

    @Test
    func `a header that only one of the statuses has is optional`() throws {
        let output = try Self.output(
            Self.status("200", Self.order),
            Self.status("201", Self.order, headers: [Self.header("Location", required: true)])
        )
        #expect(Self.text(output).contains("public var location: String?\n"))
    }

    @Test
    func `two statuses with one body are told apart by the reply's status`() throws {
        let text = Self.text(try Self.output(Self.status("200", Self.order), Self.status("201", Self.order)))
        #expect(text.contains("-> HTTP.Reply.Message<HTTP.Reply.Nothing, Shop.Order>"))
        #expect(text.contains("public func get() async throws(Shop.Failure) -> Shop.Order {"))
    }

    @Test
    func `a status without content makes the body optional`() throws {
        let text = Self.text(try Self.output(Self.status("201", Self.order), Self.status("204")))
        #expect(text.contains("public func get() async throws(Shop.Failure) -> Shop.Order? {"))
        #expect(text.contains("HTTP.Reply.Optional(HTTP.Reply.JSON(Shop.Order.coder))"))
    }

    @Test
    func `statuses with bodies of their own are the cases of one body`() throws {
        let output = try Self.output(
            Self.status("200", Self.order),
            Self.status("202", Self.note),
            Self.status("204"),
            Self.status("2XX", Self.note)
        )
        let text = Self.text(output)
        #expect(
            text.contains(
                """
                    public enum GetReply: Hashable, Sendable {
                        case ok(Shop.Order)
                        case accepted(Shop.API.Order.Reply.GetAccepted)
                        case noContent
                        case success(Shop.API.Order.Reply.GetAccepted)
                    }

                """
            )
        )
        #expect(text.contains("public func get() async throws(Shop.Failure) -> Shop.API.Order.Reply.GetReply {"))
        #expect(text.contains("case 204: .noContent\n"))
        #expect(text.contains("let code) where ![200, 202, 204].contains(code):"))
    }

    @Test
    func `a reply without a body gives nothing to the call and its headers to the reply`() throws {
        let text = Self.text(try Self.output(Self.status("202", headers: [Self.header("Location")])))
        #expect(text.contains("public func get() async throws(Shop.Failure) { _ = try await self.contract.order.get() }"))
        #expect(text.contains("-> HTTP.Reply.Message<Shop.API.Order.Reply.GetHeaders, HTTP.Reply.Nothing>"))
    }

    @Test
    func `an operation that only redirects gives the headers of the redirect`() throws {
        let headers = [Self.header("Location")]
        let text = Self.text(try Self.output(Self.status("302", headers: headers), Self.status("303", headers: headers), Self.status("400")))
        #expect(text.contains("-> HTTP.Reply.Message<Shop.API.Order.Reply.GetHeaders, HTTP.Reply.Nothing>"))
        #expect(text.contains("HTTP.Reply.Parts(HTTP.Header.reply(Shop.API.Order.Reply.GetHeaders.self), HTTP.Reply.Nothing(), redirects: true)"))
    }

    @Test
    func `a redirect with content gives the body to a client that follows it`() throws {
        let file = #""content": {"application/octet-stream": {"schema": {"type": "string", "format": "binary"}}}"#
        let text = Self.text(try Self.output(Self.status("302", file, headers: [Self.header("Location")])))
        #expect(text.contains("HTTP.Reply.Parts(HTTP.Header.reply(Shop.API.Order.Reply.GetHeaders.self), HTTP.Reply.Followed(HTTP.Reply.Octets()), redirects: true)"))
        #expect(text.contains("public func get() async throws(Shop.Failure) -> [Byte]? {"))
    }

    @Test(arguments: [("302", true), ("304", false)])
    func `a redirect without a described header is a reply, and an unchanged document is none`(code: String, isReply: Bool) throws {
        #expect(Self.text(try Self.output(Self.status(code))).contains("redirects: true") == isReply)
    }

    @Test
    func `an operation that succeeds or redirects is read by its success`() throws {
        let text = Self.text(try Self.output(Self.status("200", Self.order), Self.status("303", headers: [Self.header("Location")])))
        #expect(text.contains("func get() async throws(Shop.Failure) -> Shop.Order\n"))
        #expect(!text.contains("redirects: true"))
    }

    @Test
    func `a redirect that the response states as a success is a status beside the others`() throws {
        let range = Self.header("Range")
        let part = #""308": {"description": "", "x-success": true, "headers": {\#(range)}}"#
        let text = Self.text(try Self.output(Self.status("200", Self.order), part))
        #expect(text.contains("case status308\n"))
        #expect(text.contains("redirects: true"))
        #expect(text.contains("public var range: String?\n"))
    }

    @Test
    func `an operation whose address is an argument imports the type of an address`() throws {
        let output = try `OpenAPI Interface Tests`.output(
            paths: #"{"/order": {"put": {"x-address": "url", "responses": {\#(Self.status("200", Self.order))}}}}"#,
            schemas: #"{"Order": {"type": "object", "properties": {"id": {"type": "string"}}}}"#
        )
        let lines = try #require(output.contracts["API.Order"]).split(separator: "\n")
        #expect(lines.contains("public import IETF_RFC_3986"))
    }

    @Test
    func `a list of values in a reply header keeps a value it does not have`() throws {
        let tier = Self.header("X-Tier", #"{"type": "string", "enum": ["flex", "priority"]}"#)
        let text = Self.text(try Self.output(Self.status("200", Self.order, headers: [tier])))
        #expect(text.contains("public enum XTier: Hashable, Sendable, Form.Coded, RawRepresentable, CustomStringConvertible {"))
        #expect(text.contains("default: .other(rawValue)"))
    }

    @Test(arguments: [(order, false), (note.replacing("object", with: "array"), true)])
    func `JSON is imported publicly only where a public declaration needs it`(content: String, isPublic: Bool) throws {
        let output = try Self.output(Self.status("200", content), Self.status("204"))
        let lines = try #require(output.contracts["API.Order"]).split(separator: "\n")
        #expect(lines.contains(isPublic ? "public import JSON" : "import JSON"))
    }

    @Test
    func `a body told by its status imports privately what only its reading needs`() throws {
        let list = Self.order.replacing(##"{"$ref": "#/components/schemas/Order"}"##, with: ##"{"type": "array", "items": {"$ref": "#/components/schemas/Order"}}"##)
        let output = try Self.output(Self.status("200", list), Self.status("202", Self.order))
        let lines = try #require(output.contracts["API.Order"]).split(separator: "\n")
        #expect(lines.contains("import JSON"))
        #expect(lines.contains("import HTTP_Router_JSON"))
    }

    @Test
    func `an XML document that is stated as binary is given as its bytes`() throws {
        let document = #""content": {"application/xml": {"schema": {"type": "string", "format": "binary"}}}"#
        let output = try Self.output(Self.status("200", document))
        #expect(output.gaps.isEmpty)
        #expect(Self.text(output).contains(#"HTTP.Reply.Octets(type: "application", subtype: "xml")"#))
    }

    @Test
    func `a profile leaves a reply header out by its name`() throws {
        let status = Self.status("200", Self.order, headers: [Self.header("Link")])
        let output = try Self.output(status, omitted: ["link"])
        #expect(!Self.text(output).contains("HTTP.Reply."))
        #expect(output.replied.isEmpty)
    }

    @Test
    func `coverage lists a reply header that the sources do not hold`() throws {
        let output = try Self.output(Self.status("200", Self.order, headers: [Self.header("Link"), Self.header("X-Meta-*")]))
        let written = OpenAPI.Generator.Coverage(output, sources: output.modules().flatMap { $0.files.map(\.element) })
        #expect(written.isComplete)

        let older = try Self.output(Self.status("200", Self.order))
        let coverage = OpenAPI.Generator.Coverage(output, sources: older.contracts.map(\.element))
        #expect(coverage.replies == ["GET /order Link", "GET /order X-Meta-*"])
        #expect(!coverage.isComplete)
        #expect(coverage.description.hasPrefix("reply header missing: GET /order Link"))
    }

    @Test
    func `the coder of a reply reads and writes each status, and any other success by the open one`() {
        typealias Coded = OpenAPI.Generator.Answer.Coded
        typealias Status = OpenAPI.Generator.Route.Status
        let ok = (status: Status(code: "200", reply: .none), body: Coded.json("A") as Coded?)
        let none = (status: Status(code: "204", reply: .none), body: Coded?.none)
        let any = (status: Status(code: "2XX", reply: .none), body: Coded.json("B") as Coded?)
        let written = { (cases: [(status: Status, body: Coded?)]) in
            Coded.coder("Reply", cases).split(separator: "\n").map { String($0.drop { $0 == " " }) }.filter { $0.hasPrefix("case ") || $0.hasPrefix("default: ") }
        }

        #expect(
            written([ok, none]) == [
                "case 200: .ok(try HTTP.Reply.JSON(A.coder).parse(&reply))",
                "case 204: .noContent",
                "default: throw .malformed",
                "case (.ok(let value), 200): try HTTP.Reply.JSON(A.coder).serialize(value, into: &reply)",
                "case (.noContent, 204): break",
                "default: throw .unprintable",
            ]
        )
        #expect(
            written([ok, any]) == [
                "case 200: .ok(try HTTP.Reply.JSON(A.coder).parse(&reply))",
                "default: .success(try HTTP.Reply.JSON(B.coder).parse(&reply))",
                "case (.ok(let value), 200): try HTTP.Reply.JSON(A.coder).serialize(value, into: &reply)",
                "case (.success(let value), let code) where ![200].contains(code): try HTTP.Reply.JSON(B.coder).serialize(value, into: &reply)",
                "default: throw .unprintable",
            ]
        )
    }

    @Test
    func `the type of a reply with several statuses is recorded`() throws {
        #expect(try Self.output(Self.status("200", Self.order), Self.status("201", Self.note)).record.nested.contains("Shop.API.Order.Reply.GetReply"))
    }

    private static func offered(_ content: String...) throws -> String {
        let headers = #""headers": {"X-A": {"schema": {"type": "string"}}}"#
        let replies = zip(["200", "201"], content).map { #""\#($0)": {"description": "", \#(headers), "content": {\#($1)}}"# }
        let output = try `OpenAPI Interface Tests`.output(
            paths: #"{"/order": {"get": {"responses": {\#(replies.joined(separator: ", "))}}}}"#,
            profile: .init(namespace: "Shop", arguments: true)
        )
        return output.arguments["API.Order"] ?? ""
    }

    @Test
    func `the headers and the cases of a reply are offered as JSON only where the whole reply can be`() throws {
        let (json, number) = (#""application/json": {"schema": {"type": "string"}}"#, #""application/json": {"schema": {"type": "integer"}}"#)
        let headers = "extension Shop.API.Order.Reply.GetHeaders: JSON.Coded {"
        let cases = "extension Shop.API.Order.Reply.GetReply: JSON.Coded {"

        #expect(try Self.offered(json).contains(headers))
        #expect(try Self.offered(#""text/plain": {}"#).contains(headers))
        #expect(try !Self.offered(#""image/png": {}"#).contains(headers))
        let both = try Self.offered(json, number)
        #expect(both.contains(headers) && both.contains(cases))
        let mixed = try Self.offered(json, #""image/png": {}"#)
        #expect(!mixed.contains(headers) && !mixed.contains(cases))
    }
}
