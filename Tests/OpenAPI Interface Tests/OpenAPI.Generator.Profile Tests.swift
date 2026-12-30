import OpenAPI_Interface
import Path
import Testing

@Suite struct `OpenAPI.Generator.Profile Tests` {}

extension `OpenAPI.Generator.Profile Tests` {

    static func value(_ text: String) throws -> IETF.RFC.`8259`.Value {
        try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) })
    }

    @Test
    func `further descriptions join the first by path and component, and corrections are merged over both`() throws {
        let profile = try Self.profile(
            """
            {"namespace": "Shop", "also": ["more.json"],
             "corrections": {"components": {"schemas": {"order": {"type": "string", "allOf": null}}}}}
            """
        )
        #expect(profile.also == ["more.json"])
        let described = try profile.description(
            try Self.value(#"{"info": {"title": "a"}, "paths": {"/a": {}}, "components": {"schemas": {"order": {"allOf": [], "type": "object"}}}}"#),
            with: [try Self.value(#"{"info": {"title": "b"}, "paths": {"/b": {}}, "components": {"schemas": {"item": {}}}}"#)]
        )
        #expect(
            described
                == (try Self.value(
                    #"{"info": {"title": "a"}, "paths": {"/a": {}, "/b": {}}, "components": {"schemas": {"order": {"type": "string"}, "item": {}}}}"#
                ))
        )
    }

    @Test(arguments: [
        (#"{"type": "string", "$ref": null}"#, #"{"description": "a", "type": "string"}"#),
        (#"{"type": "string"}"#, #"{"description": "a", "type": "string"}"#),
        (#"{"type": "string", "nullable": true}"#, #"{"description": "a", "type": "string", "nullable": true}"#),
        (##"{"$ref": "#/b"}"##, ##"{"$ref": "#/b", "description": "a"}"##),
        (#"{"description": "b", "x-sensitive": true}"#, ##"{"$ref": "#/a", "description": "b", "x-sensitive": true}"##),
    ])
    func `a correction that gives a schema other content takes the place of its reference`(correction: String, result: String) throws {
        let profile = try Self.profile(#"{"namespace": "Shop", "corrections": {"schema": \#(correction)}}"#)
        let described = try profile.description(try Self.value(##"{"schema": {"$ref": "#/a", "description": "a"}}"##))
        #expect(described == (try Self.value(#"{"schema": \#(result)}"#)))
    }

    @Test
    func `a correction that makes a reference nullable is refused, since a reference says that itself`() throws {
        let profile = try Self.profile(#"{"namespace": "Shop", "corrections": {"schema": {"nullable": true}}}"#)
        #expect(throws: OpenAPI.Error.self) {
            try profile.description(try Self.value(##"{"schema": {"$ref": "#/a"}}"##))
        }
    }

    @Test
    func `the numbers a profile names are integers, and a place without a number is refused`() throws {
        let value = try Self.value(#"{"a/b": {"oneOf": [{"type": "string"}, {"type": "number", "minimum": 0}]}, "c": {"type": "number"}}"#)
        let profile = try Self.profile(#"{"namespace": "Shop", "integers": ["/a~1b/oneOf/1"]}"#)

        #expect(
            try profile.description(value)
                == Self.value(#"{"a/b": {"oneOf": [{"type": "string"}, {"type": "integer", "minimum": 0}]}, "c": {"type": "number"}}"#)
        )
        for place in ["/a~1b/oneOf/0", "/a~1b/oneOf/2", "/a~1b/oneOf/x", "/d", "/c/type", ""] {
            let profile = try Self.profile(#"{"namespace": "Shop", "integers": ["\#(place)"]}"#)
            #expect(throws: OpenAPI.Error.self, "\(place)") { try profile.description(value) }
        }
        #expect(throws: OpenAPI.Error.self) { try Self.profile(#"{"namespace": "Shop", "integers": ["c"]}"#) }
    }

    @Test
    func `further Swagger descriptions join by definition and parameter, and a rename moves a definition`() throws {
        let profile = try Self.profile(#"{"namespace": "Shop", "also": ["more.json"], "renames": {"more.json": {"error": "other"}}}"#)
        let described = try profile.description(
            try Self.value(##"{"paths": {"/a": {}}, "definitions": {"error": {"type": "string"}}, "parameters": {"v": {"name": "v"}}}"##),
            with: [
                try Self.value(
                    ##"{"paths": {"/b": {"$ref": "#/definitions/error"}}, "definitions": {"error": {}, "item": {}}, "parameters": {"v": {"name": "v"}}}"##
                )
            ]
        )
        #expect(
            described
                == (try Self.value(
                    ##"{"paths": {"/a": {}, "/b": {"$ref": "#/definitions/other"}}, "definitions": {"error": {"type": "string"}, "other": {}, "item": {}}, "parameters": {"v": {"name": "v"}}}"##
                ))
        )
    }

    @Test
    func `the numbers a profile names are decimals, and a place without a number is refused`() throws {
        let value = try Self.value(#"{"a": {"type": "number", "format": "float"}, "b": {"type": "number"}, "c": {"type": "string"}}"#)
        let profile = try Self.profile(#"{"namespace": "Shop", "decimals": ["/a", "/b"]}"#)
        let expected = #"{"a": {"type": "number", "format": "decimal"}, "b": {"type": "number", "format": "decimal"}, "c": {"type": "string"}}"#

        #expect(try profile.description(value) == Self.value(expected))
        for place in ["/c", "/d", ""] {
            let profile = try Self.profile(#"{"namespace": "Shop", "decimals": ["\#(place)"]}"#)
            #expect(throws: OpenAPI.Error.self, "\(place)") { try profile.description(value) }
        }
    }

    @Test
    func `a reference that points inside a component is replaced by what it points at`() throws {
        let profile = try Self.profile(#"{"namespace": "Shop"}"#)
        let described = try profile.description(
            try Self.value(
                ##"""
                {"components": {"schemas": {
                  "a/b": {"allOf": [{"type": "object"}, {"type": "string"}]},
                  "order": {"$ref": "#/components/schemas/a~1b/allOf/1", "description": "kept"},
                  "item": {"$ref": "#/components/schemas/a~1b"},
                  "loop": {"items": {"$ref": "#/components/schemas/loop/items"}}}}}
                """##
            )
        )

        #expect(
            described
                == (try Self.value(
                    ##"""
                    {"components": {"schemas": {
                      "a/b": {"allOf": [{"type": "object"}, {"type": "string"}]},
                      "order": {"type": "string", "description": "kept"},
                      "item": {"$ref": "#/components/schemas/a~1b"},
                      "loop": {"items": {"$ref": "#/components/schemas/loop/items"}}}}}
                    """##
                ))
        )
    }

    @Test
    func `two descriptions that give one name two values are refused`() throws {
        let profile = OpenAPI.Generator.Profile(namespace: "Shop")
        #expect(throws: OpenAPI.Error.self) {
            try profile.description(
                try Self.value(#"{"paths": {"/a": {"get": {}}}}"#),
                with: [try Self.value(#"{"paths": {"/a": {"get": {"tags": ["b"]}}}}"#)]
            )
        }
    }

    @Test
    func `a parameter two descriptions state in two ways keeps both, and validation words are no difference`() throws {
        let profile = try Self.profile(#"{"namespace": "Shop", "also": ["more.json"]}"#)
        let first = ##"{"paths": {}, "components": {"parameters": {"id": {"name": "a"}}, "schemas": {"code": {"maxLength": 2}}}}"##
        let second =
            ##"{"paths": {"/b": {"$ref": "#/components/parameters/id"}}, "components": {"parameters": {"id": {"name": "b"}}, "schemas": {"code": {"pattern": "x"}}}}"##
        let joined =
            ##"{"paths": {"/b": {"$ref": "#/components/parameters/id-2"}}, "components": {"parameters": {"id": {"name": "a"}, "id-2": {"name": "b"}}, "schemas": {"code": {"maxLength": 2}}}}"##
        let described = try profile.description(try Self.value(first), with: [try Self.value(second)])
        #expect(described == (try Self.value(joined)))
    }

    @Test
    func `a reference alone in an allOf is the same as the reference itself when descriptions are joined`() throws {
        let profile = try Self.profile(#"{"namespace": "Shop", "also": ["more.json"]}"#)
        let described = try profile.description(
            try Self.value(##"{"paths": {}, "components": {"schemas": {"all": {"items": {"$ref": "#/a"}}}}}"##),
            with: [try Self.value(##"{"paths": {}, "components": {"schemas": {"all": {"items": {"allOf": [{"$ref": "#/a"}, {}]}}}}}"##)]
        )
        #expect(described == (try Self.value(##"{"paths": {}, "components": {"schemas": {"all": {"items": {"$ref": "#/a"}}}}}"##)))
    }

    @Test
    func `two descriptions may give one path each its own method`() throws {
        let profile = OpenAPI.Generator.Profile(namespace: "Shop")
        let described = try profile.description(
            try Self.value(#"{"paths": {"/a": {"get": {}}}}"#),
            with: [try Self.value(#"{"paths": {"/a": {"post": {}}}}"#)]
        )
        #expect(described == (try Self.value(#"{"paths": {"/a": {"get": {}, "post": {}}}}"#)))
    }

    @Test
    func `a description in Swagger beside one in OpenAPI 3 joins as OpenAPI 3`() throws {
        let profile = try Self.profile(
            #"{"namespace": "Shop", "also": ["more.json"], "fileCorrections": {"more.json": {"servers": null}}, "renames": {"more.json": {"Item": "Thing"}}}"#
        )
        let described = try profile.description(
            try Self.value(#"{"openapi": "3.0.0", "info": {"title": "Shop", "version": "1"}, "paths": {}}"#),
            with: [
                try Self.value(
                    ##"{"swagger": "2.0", "host": "shop.example", "info": {"title": "More", "version": "1"}, "paths": {"/a": {"get": {"produces": ["application/json"], "responses": {"200": {"description": "", "schema": {"$ref": "#/definitions/Item"}}}}}}, "definitions": {"Item": {"type": "string"}}}"##
                )
            ]
        )
        let document = try OpenAPI.Document(described)

        #expect(document.servers == nil)
        #expect(described["components"]?["schemas"] == ["Thing": ["type": "string"]])
        #expect(
            described["paths"]?["/a"]?["get"]?["responses"]?["200"]?["content"]?["application/json"]?["schema"]
                == ["$ref": "#/components/schemas/Thing"]
        )
    }

    @Test
    func `a correction of one file takes a method out of that file alone`() throws {
        let profile = try Self.profile(
            #"{"namespace": "Shop", "also": ["more.json"], "fileCorrections": {"more.json": {"paths": {"/a": {"get": null}}}}}"#
        )
        let described = try profile.description(
            try Self.value(#"{"paths": {"/a": {"get": {"tags": ["a"]}}}}"#),
            with: [try Self.value(#"{"paths": {"/a": {"get": {"tags": ["b"]}, "post": {}}}}"#)]
        )
        #expect(described == (try Self.value(#"{"paths": {"/a": {"get": {"tags": ["a"]}, "post": {}}}}"#)))
    }

    @Test
    func `a correction of a file that is not joined is refused`() throws {
        let profile = try Self.profile(#"{"namespace": "Shop", "fileCorrections": {"more.json": {"paths": null}}}"#)
        #expect(throws: OpenAPI.Error.self) { try profile.description(try Self.value(#"{"paths": {}}"#)) }
    }

    @Test
    func `a component of another file is taken in, and one the description gives otherwise gets the file's name`() throws {
        let value = try Self.value(
            ##"{"a": {"$ref": "../common/problem.json#/components/schemas/Problem"}, "components": {"schemas": {"name": {"type": "integer"}}}}"##
        )
        #expect(OpenAPI.Generator.Bundle.references(of: value, at: "Tests/shop/shop.json") == ["Tests/common/problem.json"])
        let bundle = OpenAPI.Generator.Bundle(
            path: "Tests/shop/shop.json",
            files: [
                "Tests/common/problem.json": try Self.value(
                    ##"{"components": {"schemas": {"Problem": {"properties": {"of": {"$ref": "#/components/schemas/name"}, "within": {"$ref": "#/components/schemas/Problem"}}}, "name": {"type": "string"}, "unused": {}}}}"##
                )
            ]
        )
        let expected = try Self.value(
            ##"{"a": {"$ref": "#/components/schemas/Problem"}, "components": {"schemas": {"name": {"type": "integer"}, "name_problem": {"type": "string"}, "Problem": {"properties": {"of": {"$ref": "#/components/schemas/name_problem"}, "within": {"$ref": "#/components/schemas/Problem"}}}}}}"##
        )
        #expect(try bundle.joined(value) == expected)
    }

    @Test
    func `a reference to a file that is not there is left for a correction`() throws {
        let value = try Self.value(##"{"a": {"$ref": "./openapi.yaml#/definitions/Context"}}"##)

        #expect(try OpenAPI.Generator.Bundle(path: "Tests/shop/shop.yml").joined(value) == value)
    }

    @Test
    func `what a correction takes out is taken out of each description before they are joined`() throws {
        let profile = try Self.profile(
            #"{"namespace": "Shop", "also": ["more.json"], "corrections": {"paths": {"/any": null}}}"#
        )
        let described = try profile.description(
            try Self.value(#"{"paths": {"/a": {}, "/any": {"get": {"tags": ["a"]}}}}"#),
            with: [try Self.value(#"{"paths": {"/b": {}, "/any": {"get": {"tags": ["b"]}}}}"#)]
        )
        #expect(described == (try Self.value(#"{"paths": {"/a": {}, "/b": {}}}"#)))
    }

    @Test
    func `components that differ in wording agree, and a renamed one stands beside the first`() throws {
        let profile = try Self.profile(
            #"{"namespace": "Shop", "also": ["more.json"], "renames": {"more.json": {"error": "other"}}}"#
        )
        let described = try profile.description(
            try Self.value(
                #"{"paths": {}, "components": {"schemas": {"page": {"description": "a", "type": "object"}, "error": {"type": "object"}}}}"#
            ),
            with: [
                try Self.value(
                    ##"{"paths": {"/b": {"$ref": "#/components/schemas/error"}}, "components": {"schemas": {"page": {"description": "b", "type": "object"}, "error": {"type": "string"}}}}"##
                )
            ]
        )
        #expect(
            described
                == (try Self.value(
                    ##"{"paths": {"/b": {"$ref": "#/components/schemas/other"}}, "components": {"schemas": {"page": {"description": "a", "type": "object"}, "error": {"type": "object"}, "other": {"type": "string"}}}}"##
                ))
        )
    }

    @Test
    func `a renamed path of a further description stands beside the first's operation at that path`() throws {
        let profile = try Self.profile(
            #"{"namespace": "Shop", "also": ["more.json"], "renames": {"more.json": {"/a": "/a#more"}}}"#
        )
        let described = try profile.description(
            try Self.value(#"{"paths": {"/a": {"post": {"operationId": "add"}}}}"#),
            with: [try Self.value(#"{"paths": {"/a": {"post": {"operationId": "merge"}}}}"#)]
        )
        #expect(
            described
                == (try Self.value(
                    ##"{"paths": {"/a": {"post": {"operationId": "add"}}, "/a#more": {"post": {"operationId": "merge"}}}}"##
                ))
        )
    }

    @Test
    func `a further description keeps its own server on its paths`() throws {
        let profile = OpenAPI.Generator.Profile(namespace: "Shop")
        let described = try profile.description(
            try Self.value(#"{"servers": [{"url": "https://api.shop.example"}], "paths": {"/a": {}}}"#),
            with: [
                try Self.value(
                    #"{"servers": [{"url": "https://files.shop.example"}], "paths": {"/b": {}, "/c": {"servers": [{"url": "https://c.example"}]}}}"#
                ),
                try Self.value(#"{"servers": [{"url": "https://api.shop.example", "description": "again"}], "paths": {"/d": {}}}"#),
            ]
        )
        let expected =
            #"{"servers": [{"url": "https://api.shop.example"}], "paths": {"/a": {}, "#
            + #""/b": {"servers": [{"url": "https://files.shop.example"}]}, "/c": {"servers": [{"url": "https://c.example"}]}, "/d": {}}}"#
        #expect(described == (try Self.value(expected)))
    }

    @Test
    func `components that differ in a field named description do not agree`() throws {
        let profile = OpenAPI.Generator.Profile(namespace: "Shop")
        #expect(throws: OpenAPI.Error.self) {
            try profile.description(
                try Self.value(#"{"components": {"schemas": {"a": {"properties": {"description": {"type": "string"}}}}}}"#),
                with: [try Self.value(#"{"components": {"schemas": {"a": {"properties": {}}}}}"#)]
            )
        }
    }

    typealias Shop = `OpenAPI Interface Tests`

    static func profile(_ text: String) throws -> OpenAPI.Generator.Profile {
        try OpenAPI.Generator.Profile(try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) }))
    }

    static let one = Shop.operation(reply: ##"{"$ref": "#/components/schemas/order"}"##)

    static let order = #"{"order": {"type": "object", "properties": {"id": {"type": "string"}}}}"#
}

extension `OpenAPI.Generator.Profile Tests` {

    @Test
    func `a profile is read from its file`() throws {
        let profile = try Self.profile(
            """
            {"namespace": "Shop", "root": "/v1", "outside": ["/oauth"], "spelling": {"separator": ".", "ending": ".json"},
             "operations": {"GET /v1/orders": "all"}, "steps": {"/v1/orders/{id}": "order"},
             "types": {"order": "Purchase"}, "values": {"order": {"state": ["open", "paid"]}}, "omitted": ["CF-RAY"]}
            """
        )
        let expected = OpenAPI.Generator.Profile(
            namespace: "Shop",
            root: try #require(OpenAPI.Path("/v1")),
            outside: [try #require(OpenAPI.Path("/oauth"))],
            spelling: .init(separator: ".", ending: ".json"),
            operations: ["GET /v1/orders": "all"],
            steps: ["/v1/orders/{id}": "order"],
            types: ["order": "Purchase"],
            values: ["order": ["state": ["open", "paid"]]],
            omitted: ["CF-RAY"]
        )
        #expect(profile == expected)
    }

    @Test
    func `a profile without a namespace is refused`() {
        #expect(throws: OpenAPI.Error.missing("namespace", at: JSON_Schema.Location())) { try Self.profile("{}") }
    }

    @Test
    func `a profile with an entry the generator does not know is refused`() {
        #expect(throws: OpenAPI.Error.unexpected("x", at: JSON_Schema.Location(["name"]))) {
            try Self.profile(#"{"namespace": "Shop", "name": "x"}"#)
        }
    }
}

extension `OpenAPI.Generator.Profile Tests` {

    @Test
    func `an operation, a type and a step take the names of the profile`() throws {
        let output = try Shop.output(
            paths: #"{"/orders/{id}": {"get": \#(Self.one)}}"#,
            schemas: Self.order,
            profile: .init(
                namespace: "Shop",
                operations: ["GET /orders/{id}": "fetch"],
                steps: ["/orders/{id}": "order"],
                types: ["order": "Purchase"]
            )
        )
        #expect(output.record.operations == ["GET /orders/{id}": "orders.fetch(id:)"])
        #expect(output.record.calls == ["GET /orders/{id}": "order(_:).fetch"])
        #expect(output.record.types == ["order": "Purchase"])
        let contract = try #require(output.contracts["API.Orders"])
        #expect(contract.contains("func fetch(id: String) async throws(Shop.Failure) -> Shop.Purchase\n"))
        #expect(output.contracts["Path.Order"]?.contains("public func order(_ id: String) -> Shop.Path.Order {") == true)
        #expect(output.contracts["Path.Order"]?.contains("{ try await self.contract.orders.fetch(id: self.id) }") == true)
        #expect(output.types["Types.Purchase"]?.contains("    public struct Purchase: ") == true)
    }

    @Test(arguments: [
        (OpenAPI.Generator.Profile(namespace: "Shop", operations: ["GET /orders": "all"]), "operations", "GET /orders", "unknown"),
        (OpenAPI.Generator.Profile(namespace: "Shop", operations: ["GET /orders/{id}": "all orders"]), "operations", "GET /orders/{id}", "invalid"),
        (OpenAPI.Generator.Profile(namespace: "Shop", operations: ["GET /orders/{id}": "call"]), "operations", "GET /orders/{id}", "taken"),
        (OpenAPI.Generator.Profile(namespace: "Shop", steps: ["/orders/{order}": "order"]), "steps", "/orders/{order}", "unknown"),
        (OpenAPI.Generator.Profile(namespace: "Shop", steps: ["/orders/{id}": "Order"]), "steps", "/orders/{id}", "invalid"),
        (OpenAPI.Generator.Profile(namespace: "Shop", prefixes: ["shop_v2.": "shop."]), "prefixes", "shop_v2.", "unknown"),
        (OpenAPI.Generator.Profile(namespace: "Shop", types: ["purchase": "Purchase"]), "types", "purchase", "unknown"),
        (OpenAPI.Generator.Profile(namespace: "Shop", types: ["order": "purchase"]), "types", "order", "invalid"),
        (OpenAPI.Generator.Profile(namespace: "Shop", types: ["order": "Path"]), "types", "order", "taken"),
        (OpenAPI.Generator.Profile(namespace: "Shop", values: ["order": ["id": ["a"]]]), "values", "order", "unknown"),
    ])
    func `an entry that does not fit the description is refused by name`(
        profile: OpenAPI.Generator.Profile,
        kind: String,
        entry: String,
        reason: String
    ) throws {
        let error = #expect(throws: OpenAPI.Generator.Error.self) {
            try Shop.output(paths: #"{"/orders/{id}": {"get": \#(Self.one)}}"#, schemas: Self.order, profile: profile)
        }
        guard case .profile(let refusals)? = error else {
            Issue.record("the profile was not refused")
            return
        }
        #expect(refusals.map(\.entry) == [entry])
        #expect(refusals.map(\.kind.rawValue) == [kind])
        #expect(refusals.map { String(describing: $0.reason) } == [reason])
    }

    @Test
    func `the longest beginning of a schema's name takes the one the profile gives, and a type of the profile goes first`() throws {
        let object = #"{"type": "object", "properties": {"id": {"type": "string"}}}"#
        let property = { (name: Swift.String) in ##""\##(name)": {"$ref": "#/components/schemas/\##(name)"}"## }
        let names = ["log_v2.Entry", "log_v2.old.Entry", "log_v2.Page"]
        let output = try Shop.output(
            paths: #"{"/log": {"get": \#(Shop.operation(reply: #"{"type": "object", "properties": {\#(names.map(property).joined(separator: ", "))}}"#))}}"#,
            schemas: "{\(names.map { "\"\($0)\": \(object)" }.joined(separator: ", "))}",
            profile: OpenAPI.Generator.Profile(
                try IETF.RFC.`8259`.Decode.parse(
                    #"{"namespace": "Shop", "types": {"log_v2.Page": "Sheet"}, "prefixes": {"log_v2.": "log.", "log_v2.old.": "past."}}"#.utf8.map { Byte($0) }
                )
            )
        )

        #expect(output.record.types == ["log_v2.Entry": "LogEntry", "log_v2.old.Entry": "PastEntry", "log_v2.Page": "Sheet"])
    }

    @Test
    func `a separator splits a path word, and the last part is the call`() throws {
        let output = try Shop.output(
            paths: #"{"/chat.postMessage": {"post": \#(Shop.operation())}, "/users.list": {"get": \#(Shop.operation())}}"#,
            profile: .init(namespace: "Shop", spelling: .init(separator: "."))
        )
        #expect(output.record.operations == ["POST /chat.postMessage": "chat.postMessage()", "GET /users.list": "users.list()"])
        #expect(output.record.calls == ["POST /chat.postMessage": "chat.postMessage", "GET /users.list": "users.list"])
        #expect(output.contracts["API.Chat"]?.contains("        .post\n        \"chat.postMessage\"\n") == true)
    }

    @Test
    func `the ending of a path is no part of its words, and stays in its route`() throws {
        let get = #"{"get": \#(Shop.operation())}"#
        let paths = #"{"/calls.json": \#(get), "/calls/{sid}.json": \#(get), "/calls/{sid}/events.json": \#(get)}"#
        let output = try Shop.output(paths: paths, profile: .init(namespace: "Shop", spelling: .init(ending: ".json")))
        #expect(output.gaps.isEmpty)
        #expect(
            output.record.operations == [
                "GET /calls/{sid}/events.json": "calls.events.get(sid:)",
                "GET /calls.json": "calls.get()",
                "GET /calls/{sid}.json": "calls.get(sid:)",
            ]
        )
        #expect(output.contracts["API.Calls"]?.contains("        .get\n        \"calls.json\"\n") == true)
        let member = "        \"calls\"\n        HTTP.Segment.Value<String>(ending: \".json\")\n"
        #expect(output.contracts["API.Calls"]?.contains(member) == true)
        #expect(output.contracts["API.Calls.Events"]?.contains("        \"calls\"\n        \\.sid\n        \"events.json\"\n") == true)
        #expect(try Shop.output(paths: paths).gaps.map(\.operation) == ["GET /calls/{sid}.json"])
    }

    @Test
    func `the values of the profile tell the members of a union apart`() throws {
        let event = #"{"type": "object", "required": ["event"], "properties": {"event": {"type": "string"}}}"#
        let output = try Shop.output(
            paths: ##"{"/events": {"get": \##(Shop.operation(reply: ##"{"$ref": "#/components/schemas/event"}"##))}}"##,
            schemas: ##"""
                {"event": {"anyOf": [{"$ref": "#/components/schemas/labeled"}, {"$ref": "#/components/schemas/unlabeled"}]},
                 "labeled": \##(event), "unlabeled": \##(event)}
                """##,
            profile: .init(
                namespace: "Shop",
                values: ["labeled": ["event": ["labeled"]], "unlabeled": ["event": ["unlabeled", "label_removed"]]]
            )
        )
        let text = try #require(output.types["Types.Event"])
        #expect(
            text.contains(
                """
                                if json.isObject && json["event"] == .string("labeled") { return .labeled(try Shop.Labeled.coder.parse(json: json)) }
                                if json.isObject && (json["event"] == .string("unlabeled") || json["event"] == .string("label_removed")) { return .unlabeled(try Shop.Unlabeled.coder.parse(json: json)) }

                """
            )
        )
    }

    @Test
    func `values for a property the schema does not have are refused`() {
        let schemas = ##"""
            {"event": {"anyOf": [{"$ref": "#/components/schemas/a"}, {"$ref": "#/components/schemas/b"}]},
             "a": {"type": "object", "properties": {"id": {"type": "string"}}},
             "b": {"type": "object", "properties": {"id": {"type": "string"}}}}
            """##
        #expect(throws: OpenAPI.Generator.Error.self) {
            try Shop.output(
                paths: ##"{"/events": {"get": \##(Shop.operation(reply: ##"{"$ref": "#/components/schemas/event"}"##))}}"##,
                schemas: schemas,
                profile: .init(namespace: "Shop", values: ["a": ["kind": ["a"]]])
            )
        }
    }
}

extension `OpenAPI.Generator.Profile Tests` {

    @Test
    func `a base whose discriminator names the schemas that extend it is their union`() throws {
        let description = ##"""
            {"components": {"schemas": {
              "Part": {"type": "object", "required": ["type"], "properties": {"type": {"type": "string"}},
                       "discriminator": {"propertyName": "type", "mapping": {"text": "#/components/schemas/Text"}}},
              "Text": {"type": "object", "required": ["text"], "allOf": [{"$ref": "#/components/schemas/Part"}],
                       "properties": {"type": {"type": "string", "enum": ["text"]}, "text": {"type": "string"}}}}}}
            """##
        let expected = ##"""
            {"components": {"schemas": {
              "Part": {"discriminator": {"propertyName": "type", "mapping": {"text": "#/components/schemas/Text"}},
                       "oneOf": [{"$ref": "#/components/schemas/Text"}]},
              "Text": {"type": "object", "required": ["text", "type"],
                       "properties": {"type": {"type": "string", "enum": ["text"]}, "text": {"type": "string"}}}}}}
            """##
        let profile = OpenAPI.Generator.Profile(namespace: "Shop")

        let described = try profile.description(try self.value(description))

        #expect(described == (try self.value(expected)))
    }
}

extension `OpenAPI.Generator.Profile Tests` {

    private func value(_ text: String) throws -> IETF.RFC.`8259`.Value {
        try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) })
    }
}

extension `OpenAPI.Generator.Profile Tests` {

    static func placed(_ profile: IETF.RFC.`8259`.Value) throws -> IETF.RFC.`8259`.Value {
        let length: IETF.RFC.`8259`.Value = ["name": "Content-Length", "in": "header", "type": "integer"]
        let label: IETF.RFC.`8259`.Value = ["name": "x-label", "in": "header", "type": "string"]
        let responses: IETF.RFC.`8259`.Value = ["200": ["headers": ["x-label": ["type": "string"], "Date": ["type": "string"], "x-old": ["type": "string"]]]]
        return try OpenAPI.Generator.Profile(profile).description([
            "swagger": "2.0",
            "paths": ["/": ["get": ["responses": [:]]]],
            "x-ms-paths": [
                "?a=1": ["put": ["parameters": [length, label], "responses": responses]],
                "?a=1&_overload=get": ["get": ["responses": [:]]],
            ],
        ])
    }

    @Test
    func `the profile gives a path another address, where another method of it may already stand`() throws {
        let value = try Self.placed([
            "namespace": "Shop",
            "paths": ["/": "/{box}", "?a=1": "/{box}?a=1", "?a=1&_overload=get": "/{box}?a=1"],
        ])
        #expect(value["paths"]?.object?.map(\.key) == ["/{box}", "/{box}?a=1"])
        #expect(value["paths"]?["/{box}?a=1"]?.object?.map(\.key) == ["put", "get"])
        #expect(value["x-ms-paths"] == nil)
        #expect(throws: OpenAPI.Error.missing("/gone", at: .init(["paths"]))) { try Self.placed(["namespace": "Shop", "paths": ["/gone": "/a"]]) }
        #expect(throws: OpenAPI.Error.unexpected("/b", at: .init(["paths"]))) {
            try Self.placed(["namespace": "Shop", "paths": ["/": "/b", "?a=1&_overload=get": "/b"]])
        }
    }

    @Test
    func `the profile corrects a parameter and a reply header wherever they stand, or takes them out`() throws {
        let family: IETF.RFC.`8259`.Value = ["name": "x-label-*", "type": "object"]
        let value = try Self.placed([
            "namespace": "Shop", "parameters": ["Content-Length": nil, "x-label": family], "headers": ["x-label": family, "x-old": nil],
        ])
        let put = value["x-ms-paths"]?["?a=1"]?["put"]
        #expect(put?["parameters"] == [["name": "x-label-*", "in": "header", "type": "object"]])
        #expect(put?["responses"]?["200"]?["headers"]?.object?.map(\.key) == ["x-label-*", "Date"])
        #expect(put?["responses"]?["200"]?["headers"]?["x-label-*"] == ["type": "object"])
        #expect(throws: OpenAPI.Error.missing("X-Gone", at: .init(["parameters"]))) {
            try Self.placed(["namespace": "Shop", "parameters": ["X-Gone": nil]])
        }
        #expect(throws: OpenAPI.Error.missing("X-Gone", at: .init(["headers"]))) { try Self.placed(["namespace": "Shop", "headers": ["X-Gone": nil]]) }
    }
}
