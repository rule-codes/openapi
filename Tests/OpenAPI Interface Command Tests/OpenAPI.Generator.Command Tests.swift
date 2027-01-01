#if Command
    import Command
    import File_System
    import File_System_Test_Support
    import OpenAPI_Interface_Command
    import Testing

    @Suite struct `OpenAPI.Generator.Command Tests` {}

    extension `OpenAPI.Generator.Command Tests` {

        struct Vendor {
            let root: String
        }

        static func inside(_ body: (Vendor) async throws -> Void) async throws {
            try await File.Directory.temporary { (directory: File.Directory) async throws(any Swift::Error) in
                try await body(Vendor(root: String(directory.path)))
            }
        }
    }

    extension `OpenAPI.Generator.Command Tests`.Vendor {

        func write(_ text: String, to path: String) throws {
            try File(try File.Path("\(root)/" + path)).write.atomic(text)
        }

        func text(_ path: String) throws -> String? {
            try File(try File.Path("\(root)/" + path)).read.existing().map { String(decoding: $0.map(\.underlying), as: UTF8.self) }
        }

        func written() throws -> String {
            var files: [File] = []
            try File.Directory(try File.Path(root + "/Sources")).walk.files { file in
                files.append(file)
                return .continue
            }
            var written = ""
            for file in files {
                written += String(decoding: try file.read.existing()?.map(\.underlying) ?? [], as: UTF8.self)
            }
            return written
        }

        func targets() throws -> [String] {
            try File.Directory(try File.Path(root + "/Sources")).directories().map { "\($0.name)" }.sorted()
        }

        func declare(_ targets: [String]) throws {
            let own = Dictionary(uniqueKeysWithValues: targets.map { ($0.replacing(" ", with: "_"), $0) })
            var declarations: [String] = []
            for target in targets {
                var files: [File] = []
                try File.Directory("\(root)/Sources/\(target)").walk.files { file in
                    files.append(file)
                    return .continue
                }
                var imports: Set<String> = []
                for file in files {
                    let text = String(decoding: try file.read.existing()?.map(\.underlying) ?? [], as: UTF8.self)
                    for line in text.split(separator: "\n") {
                        let words = line.split(separator: " ")
                        if words.dropLast().last == "import", let name = words.last { imports.insert(String(name)) }
                    }
                }
                let dependencies = imports.sorted().map { name in
                    own[name].map { ".target(name: \"\($0)\")" }
                        ?? ".product(name: \"\(name.replacing("_", with: " "))\", package: \"any\")"
                }
                declarations.append(".target(name: \"\(target)\", dependencies: [\(dependencies.joined(separator: ", "))])")
            }
            try write(
                "let package = Package(name: \"shop\", targets: [\n\(declarations.joined(separator: ",\n"))\n])\n",
                to: "Package.swift"
            )
        }

        func describe(_ paths: String...) throws {
            let get = #"{"get": {"responses": {"200": {"description": ""}}}}"#
            let items = paths.map { "\"\($0)\": \(get)" }.joined(separator: ", ")
            try write(#"{"openapi": "3.0.3", "info": {"title": "Shop", "version": "1"}, "paths": {\#(items)}}"#, to: "openapi.json")
        }

        func run(_ command: String, of description: String? = "openapi.json", more: [String: String] = [:]) async throws {
            var arguments = [command, "--profile", "\(root)/profile.json"]
            if let description { arguments += ["--description", "\(root)/\(description)"] }
            arguments +=
                command == "coverage"
                ? ["--sources", "\(root)/Sources"]
                : ["--record", "\(root)/record.json", "--output", "\(root)/Sources", "--counts", "\(root)/Counts", "--documentation", "\(root)/graphql.md"]
            for (name, value) in more {
                if let place = arguments.firstIndex(of: name) { arguments[arguments.index(after: place)] = value }
            }
            var parsed = try Command.parse(OpenAPI.Generator.Command.self, from: arguments, initial: .coverage(.init()))
            try await parsed.run()
        }
    }

    #if WSDL
        extension `OpenAPI.Generator.Command Tests` {

            private static let service = """
                <definitions targetNamespace="urn:t" xmlns="http://schemas.xmlsoap.org/wsdl/" xmlns:s="http://schemas.xmlsoap.org/wsdl/soap/" xmlns:t="urn:t">
                <types><schema xmlns="http://www.w3.org/2001/XMLSchema"><import namespace="urn:t" schemaLocation="types.xsd"/></schema></types>
                <message name="In"><part name="p" element="t:Ask"/></message><message name="Out"><part name="p" element="t:Told"/></message>
                <portType name="P"><operation name="Ask"><input message="t:In"/><output message="t:Out"/></operation></portType>
                <binding name="B" type="t:P"><s:binding/><operation name="Ask"><s:operation/><input><s:body/></input><output><s:body/></output></operation></binding>
                <service name="S"><port name="B" binding="t:B"><s:address location="https://t.example/a"/></port></service></definitions>
                """

            private static let types = """
                <x:schema xmlns:x="http://www.w3.org/2001/XMLSchema" xmlns:t="urn:t" targetNamespace="urn:t" elementFormDefault="qualified">
                <x:element name="Ask" type="t:Ask"/><x:element name="Told" type="t:Ask"/>
                <x:complexType name="Ask"><x:sequence><x:element name="Word" type="x:string"/></x:sequence></x:complexType></x:schema>
                """

            @Test
            func `a service that the profile names by its WSDL file is generated and covered`() async throws {
                try await Self.inside { vendor in
                    try vendor.write(Self.service, to: "service.wsdl")
                    try vendor.write(Self.types, to: "types.xsd")
                    try vendor.write(#"{"namespace": "Told", "wsdl": {"file": "\#(vendor.root)/service.wsdl"}}"#, to: "profile.json")
                    try await vendor.run("generate")
                    let written = try vendor.written()
                    #expect(written.contains("func ask(_ request: ToldContracts.API.Request.Ask) async throws(Told.Failure) -> Told.Ask"))
                    #expect(written.contains("public typealias Fault = W3C.SOAP.Fault<XML>"))
                    try await vendor.run("coverage")
                    try vendor.write("extension Told {}", to: "Sources/Told/Generated/Told.Contracts.swift")
                    try File(File.Path("\(vendor.root)/service.wsdl")).delete()
                    await #expect(throws: OpenAPI.Generator.Command.Error.self) { try await vendor.run("coverage") }
                }
            }

            @Test
            func `what a WSDL file holds and cannot be read is told, and a file that is none is named`() async throws {
                try await Self.inside { vendor in
                    try vendor.write(Self.service.replacing("<s:body/>", with: #"<s:body use="encoded"/>"#), to: "service.wsdl")
                    try vendor.write(Self.types, to: "types.xsd")
                    try vendor.write(#"{"namespace": "Told", "wsdl": {"file": "\#(vendor.root)/service.wsdl"}}"#, to: "profile.json")
                    let generated = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) { [root = vendor.root as String] in
                        try await Vendor(root: root).run("generate")
                    }
                    let told = generated.map { String(decoding: $0.standardOutputContent, as: UTF8.self) }
                    #expect(told?.hasPrefix("not read: Ask, since its use is encoded and not literal\n") == true)
                    try vendor.write("<definitions", to: "service.wsdl")
                    #expect(await Self.failure(vendor)?.hasPrefix("\(vendor.root)/service.wsdl: ") == true)
                }
            }

            @Test
            func `a service the WSDL file does not hold, and a type to mark that it does not, are named with the file`() async throws {
                try await Self.inside { vendor in
                    try vendor.write(Self.service, to: "service.wsdl")
                    try vendor.write(Self.types, to: "types.xsd")
                    let file = "\(vendor.root)/service.wsdl"
                    try vendor.write(#"{"namespace": "Told", "wsdl": {"file": "\#(file)", "service": "X"}}"#, to: "profile.json")
                    #expect(await Self.failure(vendor) == "\(file): there is no service X; the description has S")
                    try vendor.write(#"{"namespace": "Told", "wsdl": {"file": "\#(file)"}, "deprecations": {"Gone": {"a": "b"}}}"#, to: "profile.json")
                    #expect(await Self.failure(vendor)?.hasPrefix("\(file): missing(\"Gone\"") == true)
                }
            }
        }
    #endif

    extension `OpenAPI.Generator.Command Tests` {

        @Test
        func `without a description, each further profile that names one is generated with its own record`() async throws {
            try await Self.inside { vendor in
                try vendor.describe("/orders")
                try vendor.write(#"{"namespace": "Shop", "description": "\#(vendor.root)/openapi.json"}"#, to: "profile.json")
                try vendor.write(#"{"namespace": "Depot", "description": "\#(vendor.root)/openapi.json"}"#, to: "profile-depot.json")
                try vendor.write(#"{"namespace": "Shed"}"#, to: "profile-shed.json")
                try await vendor.run("generate", of: nil)
                try await vendor.run("generate", of: nil)
                #expect(try vendor.targets().contains("Shop"))
                #expect(try vendor.targets().contains("Depot"))
                #expect(!(try vendor.targets().contains("Shed")))
                #expect(try vendor.text("record-depot.json") != nil)
                #expect(try vendor.text("record-shed.json") == nil)
            }
        }

        @Test
        func `a package is written from a GraphQL schema alone, and covers it`() async throws {
            try await Self.inside { vendor in
                try vendor.write("type Query { size: Int! @scope(name: \"read\") } directive @scope(name: String!) on FIELD_DEFINITION", to: "schema.graphqls")
                try vendor.write(#"{"namespace": "Shop", "graphql": {"schema": "\#(vendor.root)/schema.graphqls", "path": "/graphql"}}"#, to: "profile.json")
                try await vendor.run("generate")
                #expect(try vendor.written().contains("public func size() async throws(Shop.Failure) -> GraphQL.Reply<Int32>"))
                #expect(try vendor.text("graphql.md")?.contains("Directive: `@scope(name: \"read\")`.") == true)
                try await vendor.run("generate")
                try await vendor.run("coverage")
                try vendor.write("type Query { size: Int! other: Int }", to: "schema.graphqls")
                await #expect(throws: OpenAPI.Generator.Command.Error.self) { try await vendor.run("coverage") }
                try vendor.write("type Query { size: }", to: "schema.graphqls")
                await #expect(throws: OpenAPI.Generator.Command.Error.self) { try await vendor.run("generate") }
            }
        }

        @Test
        func `a GraphQL schema and a description beside it make one package, and what needs an open connection is told`() async throws {
            try await Self.inside { vendor in
                try vendor.write("type Query { size: Int! } type Subscription { sold: Int! }", to: "schema.graphqls")
                let graphql = #""graphql": {"schema": "\#(vendor.root)/schema.graphqls", "path": "/graphql"}"#
                try vendor.write(#"{"namespace": "Shop", \#(graphql)}"#, to: "profile.json")
                try vendor.describe("/orders")
                let generated = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) { [root = vendor.root as String] in
                    try await Vendor(root: root).run("generate")
                }
                let told = generated.map { String(decoding: $0.standardOutputContent, as: UTF8.self) }
                #expect(told?.contains("left out: subscription sold, since a subscription needs a connection that stays open\n") == true)
                #expect(try vendor.written().contains("struct Orders: "))
                #expect(try vendor.written().contains("func size() async throws(Shop.Failure)"))
                try File(File.Path("\(vendor.root)/openapi.json")).delete()
                try vendor.write(#"{"namespace": "Shop", \#(graphql), "deprecations": {"Order": {"id": "a"}}}"#, to: "profile.json")
                #expect(await Self.failure(vendor)?.hasPrefix("\(vendor.root)/openapi.json: missing(\"schemas\"") == true)
            }
        }

        @Test
        func `a trait the package lacks is named with the file that needs it`() {
            let error = OpenAPI.Generator.Command.Error.trait("WSDL", for: "shop.wsdl")
            #expect(error.description == "shop.wsdl is read with the trait WSDL of openapi, which this package does not name")
        }

        @Test
        func `an example named in placeholders is replaced in the description, and the code stays the same`() async throws {
            try await Self.inside { vendor in
                let description = #"""
                    openapi: "3.0.3"
                    info: {title: Shop, version: "1"}
                    paths:
                      /orders:
                        get:
                          responses:
                            "200":
                              description: no error
                              content:
                                application/json:
                                  schema: {type: string}
                                  example: "printed-by-the-vendor"   # as published

                    """#
                try vendor.write(description, to: "openapi.yaml")
                try vendor.write(#"{"namespace": "Shop"}"#, to: "profile.json")
                try await vendor.run("generate", of: "openapi.yaml")
                let before = try vendor.written()
                #expect(try vendor.text("openapi.yaml") == description)

                let place = "/paths/~1orders/get/responses/200/content/application~1json/example"
                try vendor.write(#"{"namespace": "Shop", "placeholders": ["\#(place)"]}"#, to: "profile.json")
                try await vendor.run("generate", of: "openapi.yaml")
                #expect(try vendor.written() == before)
                let replaced = description.replacing("printed-by-the-vendor", with: "placeholder")
                #expect(try vendor.text("openapi.yaml") == replaced)
                #expect(try vendor.text("record.json")?.contains("\"placeholders\"") == true)
                try await vendor.run("generate", of: "openapi.yaml")
                #expect(try vendor.text("openapi.yaml") == replaced)
            }
        }

        @Test
        func `the command writes a package's files and its record, and finds the package complete`() async throws {
            try await Self.inside { vendor in
                try vendor.write(#"{"namespace": "Shop"}"#, to: "profile.json")
                try vendor.describe("/orders")
                try await vendor.run("generate")
                #expect(try vendor.written().contains("func get() async throws(Shop.Failure)"))
                #expect(try vendor.text("Sources/Shop/Generated/Shop.Exports.swift") != nil)
                #expect(try vendor.text("Counts/Shop/Generated/Shop.Routes Tests.swift")?.contains("ShopContracts.API.Orders.Get.route") == true)
                #expect(try vendor.text("Sources/Shop Types/Generated/Shop.Support.swift") != nil)
                #expect(
                    try vendor.text("record.json") == """
                        {
                          "calls": {
                            "GET /orders": "orders.get"
                          },
                          "nested": [],
                          "operations": {
                            "GET /orders": "orders.get()"
                          },
                          "types": {}
                        }

                        """
                )
                try await vendor.run("coverage")
            }
        }

        @Test
        func `the command writes nothing when a recorded name would vanish, until its entry is taken out`() async throws {
            try await Self.inside { vendor in
                try vendor.write(#"{"namespace": "Shop"}"#, to: "profile.json")
                try vendor.describe("/orders", "/items")
                try await vendor.run("generate")
                let record = try vendor.text("record.json")
                try vendor.describe("/orders", "/shops")
                let error = await #expect(throws: OpenAPI.Generator.Command.Error.self) { try await vendor.run("generate") }
                #expect(error?.description.contains("\nGET /items: items.get() would vanish\n") == true)
                #expect(try vendor.text("record.json") == record)
                #expect(try vendor.written().contains("struct Items: "))
                #expect(try !vendor.written().contains("struct Shops: "))
                try vendor.write("{}", to: "record.json")
                try await vendor.run("generate")
                #expect(try !vendor.written().contains("struct Items: "))
                #expect(try vendor.written().contains("struct Shops: "))
            }
        }

        @Test
        func `the command keeps the cases of the record, and writes nothing when the vendor takes one away`() async throws {
            try await Self.inside { vendor in
                func describe(_ values: String) throws {
                    let schema = #"{"type": "object", "properties": {"state": {"type": "string", "enum": [\#(values)]}}}"#
                    let get = #"{"get": {"responses": {"200": {"description": "", "content": {"application/json": {"schema": \#(schema)}}}}}}"#
                    try vendor.write(
                        #"{"openapi": "3.0.3", "info": {"title": "Shop", "version": "1"}, "paths": {"/orders": \#(get)}}"#,
                        to: "openapi.json"
                    )
                }
                try vendor.write(#"{"namespace": "Shop"}"#, to: "profile.json")
                try describe(#""PAID", "open""#)
                try await vendor.run("generate")
                try describe(#""paid", "PAID", "open""#)
                try await vendor.run("generate")
                #expect(try vendor.written().contains(#"case "PAID": .paid"# + "\n"))
                #expect(try vendor.written().contains(#"case "paid": .paid2"# + "\n"))
                try describe(#""paid", "PAID""#)
                let error = await #expect(throws: OpenAPI.Generator.Command.Error.self) { try await vendor.run("generate") }
                #expect(error?.description.contains("\nShop.API.Orders.Reply.Get.State open: open would vanish\n") == true)
            }
        }

        @Test
        func `a run that drops or adds a numbered target changes the manifest with it`() async throws {
            try await Self.inside { vendor in
                let fields = (1...20).map { "\"field\($0)\": {\"type\": \"string\"}" }.joined(separator: ", ")
                let schemas = (1...12).map { "\"Order\($0)\": {\"type\": \"object\", \"properties\": {\(fields)}}" }
                let paths = (1...12).map { number in
                    let reply = ##"{"application/json": {"schema": {"$ref": "#/components/schemas/Order\##(number)"}}}"##
                    return "\"/orders\(number)\": {\"get\": {\"responses\": {\"200\": {\"description\": \"\", \"content\": \(reply)}}}}"
                }
                try vendor.write(
                    "{\"openapi\": \"3.0.3\", \"info\": {\"title\": \"Shop\", \"version\": \"1\"}, \"paths\": {\(paths.joined(separator: ", "))}, "
                        + "\"components\": {\"schemas\": {\(schemas.joined(separator: ", "))}}}",
                    to: "openapi.json"
                )

                try vendor.write(#"{"namespace": "Shop", "typesShare": 1}"#, to: "profile.json")
                try await vendor.run("generate")
                let split = try vendor.targets()
                #expect(split.contains("Shop Types 1"))
                try vendor.declare(split)
                try await vendor.run("generate")

                try vendor.write(#"{"namespace": "Shop"}"#, to: "profile.json")
                try await vendor.run("generate")
                #expect(try !vendor.targets().contains("Shop Types 1"))
                #expect(try vendor.text("Package.swift")?.contains("\"Shop Types 1\"") == false)

                try vendor.write(#"{"namespace": "Shop", "typesShare": 1}"#, to: "profile.json")
                try await vendor.run("generate")
                let added = try vendor.text("Package.swift")
                #expect(added?.contains(".target(\n    name: \"Shop Types 1\",\n    dependencies: [") == true)
                #expect(added?.contains(".target(name: \"Shop Types 1\")") == true)
                try await vendor.run("generate")
                #expect(try vendor.text("Package.swift") == added)
            }
        }

        @Test
        func `a dependency that the manifest names no product for is left to be added by hand`() async throws {
            try await Self.inside { vendor in
                try vendor.write(#"{"namespace": "Shop"}"#, to: "profile.json")
                try vendor.describe("/orders")
                try await vendor.run("generate")
                try vendor.write("let package = Package(name: \"shop\", targets: [])\n", to: "Package.swift")
                let error = await Self.failure(vendor)
                #expect(error?.contains("\nadd the target \"Shop\", with the dependencies ") == true)
                #expect(error?.contains("the product of the module ") == true)
                #expect(try vendor.text("Package.swift")?.contains("name: \"Shop\",\n") == false)
            }
        }

        @Test
        func `the command leaves a folder alone that holds files it did not write`() async throws {
            try await Self.inside { vendor in
                try vendor.write(#"{"namespace": "Shop"}"#, to: "profile.json")
                try vendor.describe("/orders")
                try await vendor.run("generate")
                try File(try File.Path("\(vendor.root)/" + "record.json")).delete()
                await #expect(throws: OpenAPI.Generator.Command.Error.self) { try await vendor.run("generate") }
                #expect(try vendor.text("record.json") == nil)
            }
        }

        @Test
        func `a tab that stands as it is within a string of the description is read`() async throws {
            try await Self.inside { vendor in
                try vendor.write(#"{"namespace": "Shop"}"#, to: "profile.json")
                try vendor.write(
                    "{\"openapi\": \"3.0.3\", \"info\": {\"title\": \"A\\\\\tShop\", \"version\": \"1\", \"description\": \"a\tshop \\\"here\\\"\"}, "
                        + "\"paths\": {\"/orders\": {\"get\": {\"responses\": {\"200\": {\"description\": \"\"}}}}}}",
                    to: "openapi.json"
                )
                try await vendor.run("generate")
                try await vendor.run("coverage")
                #expect(try vendor.text("record.json") != nil)
            }
        }

        @Test
        func `the command names the operation a package lacks`() async throws {
            try await Self.inside { vendor in
                try vendor.write(#"{"namespace": "Shop"}"#, to: "profile.json")
                try vendor.describe("/orders")
                try await vendor.run("generate")
                try vendor.describe("/orders", "/items")
                let error = await #expect(throws: OpenAPI.Generator.Command.Error.self) { try await vendor.run("coverage") }
                #expect(error?.description == "the package does not cover the description:\nmissing: GET /items")
            }
        }

        @Test(arguments: [#"openapi: 3.1.0"#, #"swagger: "2.0""#])
        func `the command takes a description in YAML`(version: String) async throws {
            try await Self.inside { vendor in
                try vendor.write(#"{"namespace": "Shop"}"#, to: "profile.json")
                try vendor.write(
                    """
                    \(version)
                    info: {title: Shop, version: "1"}
                    paths:
                      /orders:
                        get:
                          responses:
                            200: {description: ""}
                    """,
                    to: "openapi.yaml"
                )
                try await vendor.run("generate", of: "openapi.yaml")
                try await vendor.run("coverage", of: "openapi.yaml")
                #expect(try vendor.written().contains("struct Orders: "))
            }
        }

        @Test
        func `a file that is not there is named`() async throws {
            try await Self.inside { vendor in
                let error = await #expect(throws: OpenAPI.Generator.Command.Error.self) { try await vendor.run("generate") }
                #expect(error?.description.hasPrefix("\(vendor.root)/profile.json: ") == true)
            }
        }

        static func failure(_ vendor: Vendor, _ command: String = "generate", _ more: [String: String] = [:]) async -> String? {
            await #expect(throws: OpenAPI.Generator.Command.Error.self) { try await vendor.run(command, more: more) }?.description
        }

        @Test
        func `a description that is no document, and a profile that does not fit it, are named with what is wrong`() async throws {
            try await Self.inside { vendor in
                try vendor.write(#"{"namespace": "Shop"}"#, to: "profile.json")
                try vendor.write("{", to: "openapi.json")
                #expect(await Self.failure(vendor)?.hasPrefix("\(vendor.root)/openapi.json: ") == true)
                try vendor.write("{}", to: "openapi.json")
                #expect(await Self.failure(vendor)?.hasPrefix("\(vendor.root)/openapi.json: missing(\"openapi\"") == true)
                let reply = ##"{"description": "", "content": {"application/json": {"schema": {"$ref": "#/components/schemas/None"}}}}"##
                try vendor.write(
                    #"{"openapi": "3.0.3", "info": {"title": "Shop", "version": "1"}, "paths": {"/a": {"get": {"responses": {"200": \#(reply)}}}}}"#,
                    to: "openapi.json"
                )
                #expect(await Self.failure(vendor)?.hasPrefix("the description cannot be generated: unresolved(") == true)
                try vendor.describe("/orders")
                try vendor.write(#"{"namespace": "Shop", "types": {"None": "Order"}}"#, to: "profile.json")
                #expect(await Self.failure(vendor)?.hasPrefix("the profile does not fit the description:\n") == true)
                #expect(try vendor.text("record.json") == nil)
            }
        }

        @Test
        func `a placeholder is refused where the description could not be read again`() async throws {
            try await Self.inside { vendor in
                let description = #"""
                    {"openapi": "3.0.3", "info": {"title": "Shop", "version": "1"}, "paths": {},
                     "components": {"schemas": {"A": {"type": "string", "example": ":"}}}}
                    """#
                try vendor.write(description, to: "openapi.json")
                try vendor.write(#"{"namespace": "Shop", "placeholders": ["/components/schemas/A/example"]}"#, to: "profile.json")
                #expect(await Self.failure(vendor)?.hasPrefix("the profile does not fit the description:\n") == true)
                #expect(try vendor.text("openapi.json") == description)
            }
        }

        @Test
        func `a further description is joined to the first, also where a placeholder is replaced`() async throws {
            try await Self.inside { vendor in
                try vendor.write(
                    #"""
                    {"openapi": "3.0.3", "info": {"title": "Shop", "version": "1"},
                     "paths": {"/items": {"get": {"responses": {"200": {"description": ""}}}}},
                     "components": {"schemas": {"Order": {"type": "object", "properties": {"id": {"type": "string"}}}}}}
                    """#,
                    to: "also.json"
                )
                try vendor.write(
                    #"""
                    {"openapi": "3.0.3", "info": {"title": "Shop", "version": "1"},
                     "paths": {"/orders": {"get": {"responses": {"200": {"description": "", "content": {"application/json": {
                         "schema": {"$ref": "#/components/schemas/Order"}}}}}}}},
                     "components": {"schemas": {"A": {"type": "string", "example": "from-the-vendor"}}}}
                    """#,
                    to: "openapi.json"
                )
                try vendor.write(
                    #"{"namespace": "Shop", "also": ["\#(vendor.root)/also.json"], "placeholders": ["/components/schemas/A/example"]}"#,
                    to: "profile.json"
                )
                try await vendor.run("generate")
                #expect(try vendor.text("openapi.json")?.contains("\"example\": \"placeholder\"") == true)
                #expect(try vendor.written().contains("struct Orders: "))
                #expect(try vendor.written().contains("struct Items: "))
                try await vendor.run("coverage")
            }
        }

        @Test
        func `a description is read with what it takes from a file beside it`() async throws {
            try await Self.inside { vendor in
                try vendor.write(#"{"namespace": "Shop"}"#, to: "profile.json")
                try vendor.write(#"{"components": {"schemas": {"Order": {"type": "object", "properties": {"id": {"type": "string"}}}}}}"#, to: "types.json")
                try vendor.write(
                    #"""
                    {"openapi": "3.0.3", "info": {"title": "Shop", "version": "1"},
                     "paths": {"/orders": {"get": {"responses": {"200": {"description": "", "content": {"application/json": {
                         "schema": {"$ref": "types.json#/components/schemas/Order"}}}}}}}}}
                    """#,
                    to: "openapi.json"
                )
                try await vendor.run("generate")
                #expect(try vendor.written().contains("struct Order"))
            }
        }

        @Test
        func `files that point at each other are read once, and one that points at nothing is named`() async throws {
            try await Self.inside { vendor in
                try vendor.write(#"{"namespace": "Shop"}"#, to: "profile.json")
                func order(_ reference: String) -> String {
                    #"{"components": {"schemas": {"Order": {"type": "object", "properties": {"line": {"$ref": "\#(reference)"}}}}}}"#
                }
                try vendor.write(order("lines.json#/components/schemas/Line"), to: "types.json")
                try vendor.write(
                    ##"{"components": {"schemas": {"Line": {"type": "object", "properties": {"order": {"$ref": "types.json#/components/schemas/Order"}}}}}}"##,
                    to: "lines.json"
                )
                try vendor.write(
                    ##"""
                    {"openapi": "3.0.3", "info": {"title": "Shop", "version": "1"},
                     "paths": {"/orders": {"get": {"responses": {"200": {"description": "", "content": {"application/json": {
                         "schema": {"$ref": "types.json#/components/schemas/Order"}}}}}}}}}
                    """##,
                    to: "openapi.json"
                )
                try await vendor.run("generate")
                #expect(try vendor.written().contains("struct Line"))
                try vendor.write(order("lines.json#/components/schemas/None"), to: "types.json")
                #expect(await Self.failure(vendor)?.hasPrefix("\(vendor.root)/openapi.json: unexpected(") == true)
            }
        }

        @Test
        func `a profile and a record that hold something else are named, and so is a place that is none`() async throws {
            try await Self.inside { vendor in
                try vendor.describe("/orders")
                try vendor.write(#"{"namespace": 1}"#, to: "profile.json")
                #expect(await Self.failure(vendor)?.hasPrefix("\(vendor.root)/profile.json: unexpected(") == true)
                try vendor.write(#"{"namespace": "Shop"}"#, to: "profile.json")
                #expect(await Self.failure(vendor, "generate", ["--description": ""]) == ": Path is empty")
                try vendor.write(#"{"calls": 1}"#, to: "record.json")
                #expect(await Self.failure(vendor)?.hasPrefix("\(vendor.root)/record.json: ") == true)
            }
        }

        @Test
        func `a file that is no longer written is deleted`() async throws {
            try await Self.inside { vendor in
                try vendor.write(#"{"namespace": "Shop"}"#, to: "profile.json")
                try vendor.describe("/orders")
                try await vendor.run("generate")
                let path = "Sources/Shop/Generated/Shop.Contracts.99.swift"
                try vendor.write("extension Shop {}\n", to: path)
                try await vendor.run("generate")
                #expect(try vendor.text(path) == nil)
                #expect(try vendor.written().contains("struct Orders: "))
            }
        }

        @Test
        func `a place that cannot be written or read is named`() async throws {
            try await Self.inside { vendor in
                try vendor.write(#"{"namespace": "Shop"}"#, to: "profile.json")
                try vendor.describe("/orders")
                let none = vendor.root + "/none/record.json"
                #expect(await Self.failure(vendor, "generate", ["--record": none])?.hasPrefix(none + ": ") == true)
                #expect(await Self.failure(vendor, "generate", ["--record": ""])?.hasPrefix(": ") == true)
                let file = vendor.root + "/openapi.json"
                #expect(await Self.failure(vendor, "generate", ["--output": file, "--record": vendor.root + "/new.json"])?.hasPrefix(file + ": ") == true)
                #expect(await Self.failure(vendor, "coverage", ["--sources": ""])?.hasPrefix(": ") == true)
            }
        }

        @Test
        func `a description of another name is read where the profile names it`() async throws {
            try await Self.inside { vendor in
                try vendor.write("openapi: 3.0.3\ninfo: {title: Shop, version: \"1\"}\npaths:\n  /orders:\n    get: {responses: {\"200\": {description: ok}}}\n", to: "shop.yaml")
                try vendor.write(#"{"namespace": "Shop", "description": "\#(vendor.root)/shop.yaml"}"#, to: "profile.json")
                try await vendor.run("generate", of: nil)
                #expect(try vendor.written().contains("orders"))
                try await vendor.run("coverage", of: nil)
            }
        }

        @Test
        func `the command says how much it wrote, and what to look at`() async throws {
            try await Self.inside { vendor in
                let list = #"{"type": "object", "properties": {"data": {"type": "array", "items": {"type": "string"}}, "has_more": {"type": "boolean"}}}"#
                func answer(_ type: String, _ schema: String) -> String {
                    #"{"responses": {"200": {"description": "", "content": {"\#(type)": {"schema": \#(schema)}}}}}"#
                }
                try vendor.write(#"{"namespace": "Shop", "arguments": true}"#, to: "profile.json")
                try vendor.write(
                    #"""
                    {"openapi": "3.0.3", "info": {"title": "Shop", "version": "1"},
                     "paths": {"/feeds": {"get": \#(answer("application/xml", #"{"type": "object", "properties": {"id": {"type": "string"}}}"#))}, "/vectors": {"get": \#(answer("application/json", list))},
                               "/files": {"get": \#(answer("image/png", #"{"type": "string", "format": "binary"}"#))}}}
                    """#,
                    to: "openapi.json"
                )
                let generated = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) { [root = vendor.root as String] in
                    try await Vendor(root: root).run("generate")
                }
                #expect(
                    generated.map { String(decoding: $0.standardOutputContent, as: UTF8.self) } == """
                        3 calls and 0 types in 14 files
                        reply without a model: GET /feeds (application/xml)
                        a name to look at: GET /vectors is get, but its reply looks like a list: name it list in the profile, or keep it
                        left out of the arguments: GET /files, since its reply is neither JSON nor text

                        """
                )
                try vendor.describe("/orders", "/items")
                try vendor.write(#"{"namespace": "Shop"}"#, to: "profile.json")
                try vendor.write("{}", to: "record.json")
                try await vendor.run("generate")
                try vendor.describe("/orders")
                let covered = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) { [root = vendor.root as String] in
                    try await Vendor(root: root).run("coverage")
                }
                #expect(
                    covered.map { String(decoding: $0.standardOutputContent, as: UTF8.self) } == """
                        all 1 operations of the description are in \(vendor.root)/Sources
                        not in the description: GET /items

                        """
                )
            }
        }
    }
#endif
