import Testing

@testable import OpenAPI_Interface

@Suite struct `OpenAPI.Generator.Raw Tests` {}

extension `OpenAPI.Generator.Raw Tests` {

    typealias Raw = OpenAPI.Generator.Raw

    @Test
    func `a body is raw where its media type is one, and is neither JSON, a form nor XML`() {
        #expect(Raw(body: "text/plain; charset=utf-8") == .text)
        #expect(Raw(body: "application/octet-stream") == .octets)
        #expect(Raw(body: "Image/PNG") == .media(type: "image", subtype: "png"))
        for type in ["application/json", "application/x-www-form-urlencoded", "multipart/mixed", "text/xml", "a/b+xml", "image", "image/", "image/*", "a/b/c", "-/b"] {
            #expect(Raw(body: type) == nil, "\(type)")
        }
    }

    @Test
    func `lines are of any media type that is one`() {
        #expect(Raw(lines: "application/x-ndjson") == .media(type: "application", subtype: "x-ndjson"))
        #expect(Raw(lines: "ndjson") == nil)
    }

    @Test
    func `each kind of stream has its media type`() {
        typealias Kind = OpenAPI.Generator.Profile.Stream.Kind
        #expect([Kind.events, .named, .text].allSatisfy { $0.media == "text/event-stream" })
        for kind in [Kind.events, .lines, .messages] { #expect(Kind(media: kind.media) == kind) }
        #expect(Kind.bytes.media == "application/octet-stream")
        #expect(Kind(media: "application/json") == nil)
    }
}
