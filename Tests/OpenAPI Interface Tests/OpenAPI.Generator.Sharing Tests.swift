import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Sharing Tests` {}

extension `OpenAPI.Generator.Sharing Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    static let order = ##"""
        {"type": "object", "properties": {"id": {"type": "string"}, "buyer": {"type": "object", "properties": {"name": {"type": "string"}}}}}
        """##

    static let paths = #"""
        {"/first": {"get": {"operationId": "first", "responses": {"200": {"description": "", "content": {"application/json": {"schema": \#(order)}}}}}},
         "/second": {"get": {"operationId": "second", "responses": {"200": {"description": "", "content": {"application/json": {"schema": \#(order)}}}}}}}
        """#

    static var profile: OpenAPI.Generator.Profile {
        var profile = OpenAPI.Generator.Profile(namespace: "Shop")
        profile.shared = true
        return profile
    }
}

extension `OpenAPI.Generator.Sharing Tests` {

    @Test
    func `a shape two replies repeat is one type, and what stands within it once stays nested`() throws {
        let output = try Shop.output(paths: Self.paths, profile: Self.profile)
        let text = Shop.all(output).joined()

        #expect(text.ranges(of: "struct FirstReply:").count == 1)
        #expect(text.ranges(of: "struct Buyer:").count == 1)
        #expect(output.record.types.map(\.element) == ["FirstReply"])
    }

    @Test
    func `without the setting each place has types of its own`() throws {
        let output = try Shop.output(paths: Self.paths)

        #expect(Shop.all(output).joined().ranges(of: "struct Buyer:").count == 2)
        #expect(output.record.types.isEmpty)
    }

    @Test
    func `a recorded shape keeps its name when an earlier place with it appears`() throws {
        let earlier = try Shop.output(paths: Self.paths, profile: Self.profile)
        let added = #"""
            {"/added": {"get": {"operationId": "added", "responses": {"200": {"description": "", "content": {"application/json": {"schema": \#(Self.order)}}}}}},
            """#
        let paths = added + Self.paths.dropFirst()
        let output = try Shop.output(paths: paths, profile: Self.profile, record: earlier.record)

        #expect(output.record.types.map(\.element) == ["FirstReply"])
    }

    @Test
    func `a recorded type whose name opens with its bracket names no shape`() throws {
        var record = OpenAPI.Generator.Record()
        record.types["(text)"] = "Text"
        let output = try Shop.output(paths: Self.paths, profile: Self.profile, record: record)

        #expect(output.record.types.map(\.element) == ["FirstReply"])
    }
}
