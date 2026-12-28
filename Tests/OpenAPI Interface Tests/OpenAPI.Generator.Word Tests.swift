import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Word Tests` {}

extension `OpenAPI.Generator.Word Tests` {

    typealias Shop = `OpenAPI Interface Tests`

    static func output(steps: OpenAPI.Map<String> = [:]) throws -> OpenAPI.Generator.Output {
        try Shop.output(
            paths: #"{"/api/embed": {"post": {"responses": {}}}, "/api/tags": {"get": {"responses": {}}}}"#,
            profile: .init(namespace: "Shop", steps: steps)
        )
    }
}

extension `OpenAPI.Generator.Word Tests` {

    @Test
    func `the profile names a path word that would be given Value`() throws {
        #expect(try Self.output().record.operations["POST /api/embed"] == "api.embedValue.create()")

        let output = try Self.output(steps: ["/api/embed": "embeddings"])

        #expect(output.record.operations["POST /api/embed"] == "api.embeddings.create()")
        #expect(output.record.calls["POST /api/embed"] == "api.embeddings.create")
    }

    @Test(arguments: ["embed", "tags", "Not One"])
    func `a name for a path word that is reserved, taken or no name is refused`(name: String) {
        #expect(throws: (any Swift.Error).self) { try Self.output(steps: ["/api/embed": name]) }
    }
}

extension `OpenAPI.Generator.Word Tests` {

    @Test
    func `a profile that names every word under one path leaves nothing to clash with`() throws {
        let output = try Shop.output(
            paths: #"{"/api/embed": {"post": {"responses": {}}}}"#,
            profile: .init(namespace: "Shop", steps: ["/api": "service", "/api/embed": "embeddings"], arguments: true)
        )

        #expect(output.record.operations["POST /api/embed"] == "service.embeddings.create()")
    }
}

extension `OpenAPI.Generator.Word Tests` {

    @Test
    func `a word beside a held parameter of the same name leaves the parameter another name in storage`() throws {
        let output = try Shop.output(paths: #"{"/realms/{realm}/roles/realm": {"get": \#(Shop.operation())}}"#)
        let text = Shop.all(output).joined()

        #expect(text.contains("package let realmHeld: String"))
        #expect(!text.contains("package let realm: String"))
        #expect(text.contains("public var realm: Shop.Path.Realm.Roles.Realm { .init(contract: contract, realmHeld: realmHeld) }"))
    }
}

extension `OpenAPI.Generator.Word Tests` {

    @Test
    func `a path word that would name the router of the contract is given Value`() throws {
        let output = try Shop.output(paths: #"{"/api/router": {"get": \#(Shop.operation())}}"#)

        #expect(output.record.operations["GET /api/router"] == "api.routerValue.get()")
    }
}
