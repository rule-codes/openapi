import Testing

@testable import OpenAPI_Interface

@Suite struct `OpenAPI.Server+base Tests` {}

extension `OpenAPI.Server+base Tests` {

    static func server(_ url: String) throws -> OpenAPI.Server {
        let text = #"{"openapi": "3.0.3", "info": {"title": "a", "version": "1"}, "paths": {}, "servers": [{"url": "\#(url)"}]}"#
        let document = try OpenAPI.Document(try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) }))
        return try #require(document.servers?.first)
    }

    @Test(arguments: [
        ("https://shop.example", "https://shop.example", "/"), ("https://shop.example/v1//", "https://shop.example", "/v1"), ("/v1/a", nil, "/v1/a"),
        ("https://{region}.shop.example/v1", nil, "/v1"), ("https:///v1", nil, "/v1"), ("https://shop.example/{base}", "https://shop.example", "/"),
    ])
    func `a server's address is its origin, where it is fixed, and its base path`(url: String, origin: String?, base: String) throws {
        let server = try Self.server(url)

        #expect(server.origin == origin)
        #expect(server.base == OpenAPI.Path(base) || base == "/" && server.base == OpenAPI.Path([]))
    }

    @Test
    func `a host before the description's own is a prefix where its variables are known`() throws {
        let own = try Self.server("https://shop.example")
        let account = try Self.server("https://{account}.shop.example")

        #expect(account.prefix(before: own, knowing: ["Account"]) == "{account}.")
        #expect(account.prefix(before: own, knowing: []) == nil)
        #expect(account.prefix(before: try Self.server("http://shop.example"), knowing: ["account"]) == nil)
        #expect(account.prefix(before: account, knowing: ["account"]) == nil)
        #expect(account.prefix(before: nil, knowing: ["account"]) == nil)
    }

    @Test(arguments: ["https://{}.shop.example", "https://{account.shop.example", "https://{{account}}.shop.example"])
    func `a host whose braces hold no name is no prefix`(url: String) throws {
        let own = try Self.server("https://shop.example")

        #expect(try Self.server(url).prefix(before: own, knowing: ["account"]) == nil)
    }

    @Test
    func `a host moves to another that shares a variable, where it needs no other`() throws {
        let from = try Self.server("https://{region}.shop.example")
        let to = try Self.server("https://files-{region}.{account}.example")
        let moved = try #require(to.moved(from: from, knowing: ["Account"]))

        #expect(moved.host == "files-{region}.{account}.example" && moved.from == "{region}.shop.example")
        #expect(to.moved(from: from, knowing: []) == nil)
        #expect(try Self.server("https://{account}.example").moved(from: from, knowing: ["account"]) == nil)
        #expect(from.moved(from: from, knowing: []) == nil)
    }

    @Test
    func `a parameter told by JSON that states no schema takes anything`() throws {
        let text = #"{"/a": {"get": {"parameters": [{"name": "q", "in": "query", "content": {"application/json": {}}}], "responses": {}}}}"#
        let output = try `OpenAPI Interface Tests`.output(paths: text)

        #expect(output.gaps.isEmpty)
        #expect(output.contracts.map(\.element).joined().contains("public var q: "))
    }
}
