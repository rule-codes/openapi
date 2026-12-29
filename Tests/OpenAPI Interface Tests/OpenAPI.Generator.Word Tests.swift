import Testing

@testable import OpenAPI_Interface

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

extension `OpenAPI.Generator.Word Tests` {

    @Test
    func `a call that is its path's own gives its whole reply under the word reply`() throws {
        let reply = #"{"200": {"description": "", "headers": {"x-b": {"schema": {"type": "string"}}}, "content": {"application/json": {"schema": {"type": "string"}}}}}"#
        let id = #""parameters": [{"name": "id", "in": "path", "required": true, "schema": {"type": "string"}}], "#
        let cancel = #"{"post": {\#(id)"responses": \#(reply)}}"#
        let output = try `OpenAPI Interface Tests`.output(paths: #"{"/orders/{id}/cancel": \#(cancel), "/orders/{id}/cancel/note": \#(cancel)}"#)

        #expect(output.record.operations["POST /orders/{id}/cancel"] == "orders.cancel.callAsFunction(id:)")
        #expect(output.contracts.map(\.element).joined().contains("public func reply() async throws(Shop.Failure)"))
    }

    @Test
    func `a name given to the steps of two words at one place is taken`() throws {
        let item = { (name: String) in
            #"{"get": {"parameters": [{"name": "\#(name)", "in": "path", "required": true, "schema": {"type": "string"}}], "responses": {}}}"#
        }
        let error = #expect(throws: OpenAPI.Generator.Error.self) {
            try `OpenAPI Interface Tests`.output(
                paths: #"{"/orders/{a}": \#(item("a")), "/bills/{b}": \#(item("b"))}"#,
                profile: .init(namespace: "Shop", steps: ["/orders/{a}": "paper", "/bills/{b}": "paper"])
            )
        }
        guard case .profile(let refusals)? = error else {
            Issue.record("the steps were not refused")
            return
        }
        #expect(refusals.map(\.description) == ["steps /orders/{a}", "steps /bills/{b}"].map { "\($0): the name is already used at its place" })
    }
}

extension `OpenAPI.Generator.Word Tests` {

    static func item(_ name: String) -> String {
        #"{"get": {"parameters": [{"name": "\#(name)", "in": "path", "required": true, "schema": {"type": "string"}}], "responses": {}}}"#
    }

    @Test
    func `one name for two words at one place is taken the second time`() {
        let error = #expect(throws: OpenAPI.Generator.Error.self) {
            try Shop.output(
                paths: #"{"/orders": {"get": \#(Shop.operation())}, "/bills": {"get": \#(Shop.operation())}}"#,
                profile: .init(namespace: "Shop", steps: ["/orders": "papers", "/bills": "papers"])
            )
        }
        guard case .profile(let refusals)? = error else {
            Issue.record("the step was not refused")
            return
        }
        #expect(refusals.map(\.description) == ["steps /bills: the name is already used at its place"])
    }

    @Test
    func `two parameters at one place that have no name of their own are two steps`() throws {
        let output = try Shop.output(paths: #"{"/orders/{id}/a": \#(Self.item("id")), "/orders/{name}/b": \#(Self.item("name"))}"#)

        #expect(output.contracts.names.filter { $0.hasPrefix("Path.Orders.Item") } == ["Path.Orders.Item", "Path.Orders.Item.A", "Path.Orders.ItemStep", "Path.Orders.ItemStep.B"])
    }

    @Test
    func `the second of two calls with one name at one place keeps the name of its contract`() throws {
        let output = try Shop.output(
            paths: #"{"/orders": {"get": \#(Shop.operation())}, "/orders.json": {"get": \#(Shop.operation())}}"#,
            profile: .init(namespace: "Shop", spelling: .init(ending: ".json"))
        )

        #expect(output.record.calls == ["GET /orders": "orders.get", "GET /orders.json": "orders.getOrders"])
    }

    @Test
    func `a parameter with the name of a call after it is held under another name`() throws {
        let output = try Shop.output(paths: #"{"/orders/{get}": \#(Self.item("get")), "/bills/{day}": \#(Self.item("day"))}"#)
        let text = output.contracts.map(\.element).joined()

        #expect(text.contains("package let getHeld: String\n"))
        #expect(text.contains("package let day: String\n"))
    }

    @Test
    func `a step holds a parameter under its own name where a call of that name takes more`() throws {
        let body =
            #"{"parameters": [{"name": "create", "in": "path", "required": true, "schema": {"type": "string"}}], "requestBody": {"content": {"application/json": {"schema": {"type": "string"}}}}, "responses": {}}"#
        let text = try Shop.output(paths: #"{"/orders/{create}/notes": {"post": \#(body)}}"#).contracts.map(\.element).joined()

        #expect(text.contains("package let create: String\n") && !text.contains("createHeld"))
    }

    @Test
    func `the modules a path needs are those of the calls it holds`() throws {
        let get = Shop.operation()
        let output = try Shop.output(paths: #"{"/orders": {"get": \#(get)}, "/orders/notes": {"get": \#(get)}, "/bills/{id}": \#(Self.item("id"))}"#)

        #expect(
            output.reached == [
                "Path": [], "Path.Orders": ["API.Orders"], "Path.Orders.Notes": ["API.Orders", "API.Orders.Notes"], "Path.Bills": [], "Path.Bills.Item": ["API.Bills"],
            ]
        )
    }

    @Test
    func `a post after a parameter is an action, unless a parameter follows it`() throws {
        let post = Self.item("id").replacing("\"get\"", with: "\"post\"")
        let alone = try Shop.output(paths: #"{"/orders/{id}/cancel": \#(post)}"#)
        let followed = try Shop.output(paths: #"{"/orders/{id}/cancel": \#(post), "/orders/{id}/cancel/{day}": \#(Self.item("id"))}"#)

        #expect(alone.record.operations["POST /orders/{id}/cancel"] == "orders.cancel(id:)")
        #expect(followed.record.operations["POST /orders/{id}/cancel"] == "orders.cancel.create(id:)")
    }
}
