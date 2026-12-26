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

        func describe(_ paths: String...) throws {
            let get = #"{"get": {"responses": {"200": {"description": ""}}}}"#
            let items = paths.map { "\"\($0)\": \(get)" }.joined(separator: ", ")
            try write(#"{"openapi": "3.0.3", "info": {"title": "Shop", "version": "1"}, "paths": {\#(items)}}"#, to: "openapi.json")
        }

        func run(_ command: String, of description: String = "openapi.json") async throws {
            var arguments = [command, "--description", "\(root)/\(description)", "--profile", "\(root)/profile.json"]
            arguments +=
                command == "coverage"
                ? ["--sources", "\(root)/Sources"]
                : ["--record", "\(root)/record.json", "--output", "\(root)/Sources", "--counts", "\(root)/Counts"]
            var parsed = try Command.parse(OpenAPI.Generator.Command.self, from: arguments, initial: .coverage(.init()))
            try await parsed.run()
        }
    }

    extension `OpenAPI.Generator.Command Tests` {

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
                #expect(try vendor.written().contains(#"case "paid": .paidValue"# + "\n"))
                try describe(#""paid", "PAID""#)
                let error = await #expect(throws: OpenAPI.Generator.Command.Error.self) { try await vendor.run("generate") }
                #expect(error?.description.contains("\nShop.API.Orders.Reply.Get.State open: open would vanish\n") == true)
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
    }
#endif
