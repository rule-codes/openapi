import Testing

@testable import OpenAPI_Interface

@Suite struct `OpenAPI.Generator.Route.Version Tests` {}

extension `OpenAPI.Generator.Route.Version Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    static func content(_ types: (String, String)...) -> String {
        let entries = types.map { type, member in
            #""application/\#(type)": {"schema": {"type": "object", "properties": {"\#(member)": {"type": "string"}}}}"#
        }
        return #""content": {\#(entries.joined(separator: ", "))}"#
    }

    static func output(_ method: String, sent: String? = nil, answered: String? = nil) throws -> OpenAPI.Generator.Output {
        var parts: [String] = []
        if let sent { parts.append(#""requestBody": {\#(sent)}"#) }
        parts.append(#""responses": {"200": {"description": ""\#(answered.map { ", " + $0 } ?? "")}}"#)
        return try Shop.output(paths: #"{"/orders": {"\#(method)": {\#(parts.joined(separator: ", "))}}}"#)
    }

    static func text(_ output: OpenAPI.Generator.Output) -> String { Shop.all(output).joined() }
}

extension `OpenAPI.Generator.Route.Version Tests` {

    @Test
    func `a request body in two versions of JSON whose schemas differ has a call for each`() throws {
        let output = try Self.output("post", sent: Self.content(("vnd.order.v1+json", "name"), ("vnd.order.v2+json", "title")))
        let key = "POST /orders#Content-Type=application/vnd.order.v2+json"

        #expect(output.record.operations[key] == "orders.createOrderV2(_:)")
        #expect(output.described == ["POST /orders", key])
        #expect(Self.text(output).contains("title"))
        #expect(OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element)).isComplete)
    }

    @Test
    func `a reply in two versions of JSON whose schemas differ has a call for each, which asks for its version`() throws {
        let output = try Self.output("get", answered: Self.content(("vnd.order.v1+json", "name"), ("vnd.order.v2+json", "title")))
        let key = "GET /orders#Accept=application/vnd.order.v2+json"
        let text = Self.text(output)

        #expect(output.record.operations[key] == "orders.getOrderV2()")
        #expect(text.contains(#".init(unchecked: "Accept"), .init(unchecked: "application/vnd.order.v2+json")"#))
        #expect(text.contains(#"(.accept, .init(unchecked: "application/vnd.order.v1+json"))"#))
        #expect(text.contains("title"))
        #expect(OpenAPI.Generator.Coverage(output, sources: output.contracts.map(\.element)).isComplete)
    }

    @Test
    func `a version that is sent and answered is one call, which asks for its version`() throws {
        let content = Self.content(("json", "name"), ("vnd.order.v2+json", "title"))
        let output = try Self.output("post", sent: content, answered: content)

        #expect(
            output.record.operations.map(\.name) == ["POST /orders", "POST /orders#Content-Type=application/vnd.order.v2+json"]
        )
        #expect(Self.text(output).contains(#"(.accept, .init(unchecked: "application/vnd.order.v2+json"))"#))
    }

    @Test
    func `a path that fixes the version it accepts asks for it once`() throws {
        let type = "application/vnd.order.v2+json"
        let content = Self.content(("vnd.order.v2+json", "name"))
        let output = try Shop.output(
            paths: #"{"/orders#Accept=\#(type)": {"get": {"responses": {"200": {"description": "", \#(content)}}}}}"#
        )
        let text = Self.text(output)

        #expect(text.contains(#".init(unchecked: "Accept"), .init(unchecked: "\#(type)")"#))
        #expect(!text.contains("(.accept,"))
    }

    @Test
    func `versions of one schema are one call`() throws {
        let content = Self.content(("vnd.order.v1+json", "name"), ("vnd.order.v2+json", "name"))
        let output = try Self.output("post", sent: content, answered: content)

        #expect(output.record.operations.map(\.name) == ["POST /orders"])
    }
}
