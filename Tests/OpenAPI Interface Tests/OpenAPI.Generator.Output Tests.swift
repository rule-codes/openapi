import Testing

@testable import OpenAPI_Interface

@Suite struct `OpenAPI.Generator.Output Tests` {

    typealias Output = OpenAPI.Generator.Output

    static let formats: [OpenAPI.Generator.Format] = [
        .byte, .init(name: "date", value: "Day", modules: .named("Day")), .init(name: "int64", value: "Int64", modules: nil),
        .init(name: "uri-template", value: "Template", modules: .template),
    ]

    @Test(
        arguments: [
            (100, [[3, 4, 5]]), (12, [[3, 4, 5]]), (6, [[3, 4], [5]]), (4, [[3], [4], [5]]), (1, [[3], [4], [5]]), (0, [[3], [4], [5]]),
            (-1, [[3], [4], [5]]),
        ] as [(Int, [[Int]])]
    )
    func `sizes are grouped in their order into even shares of what a limit allows`(_ limit: Int, _ groups: [[Int]]) {
        #expect(Output.grouped([3, 4, 5], within: limit) { $0 } == groups)
    }

    @Test
    func `a namespace that begins with a digit names its modules bare and its holders in backticks`() throws {
        let orders = #"{"/orders": {"get": \#(`OpenAPI Interface Tests`.operation(reply: #"{"type": "string"}"#))}}"#
        let output = try `OpenAPI Interface Tests`.output(paths: orders, profile: .init(namespace: "`3D`.Shop"))
        let modules = output.modules()

        #expect(output.module == "3D.Shop")
        #expect(modules.map(\.name) == ["3D Shop Types", "3D.Shop"])
        #expect(modules.last?.files["Contracts"]?.contains("public enum `3DShopContracts` {}") == true)
        #expect(modules.last?.files["Contracts"]?.contains("public typealias API = `3DShopContracts`.API") == true)
        #expect(modules.last?.files["Contracts.1"]?.contains("public import _D_Shop_Types") == true)
    }

    @Test
    func `a description with no operations has its types and no contract`() throws {
        let output = try `OpenAPI Interface Tests`.output(paths: "{}", schemas: #"{"Order": {"type": "object", "properties": {"id": {"type": "string"}}}}"#)
        let modules = output.modules()

        #expect(output.contracts.map(\.name) == [])
        #expect(modules.map(\.name) == ["Shop Types", "Shop"])
        #expect(modules.last?.files.map(\.name) == ["Exports"])
    }

    @Test
    func `a namespace with a space in a word names its holders without the space`() {
        let placement = Output.Placement(["API": 1, "API.Orders": 5], of: "Shop.`Key Vault`", within: 5)

        #expect(placement.holder(0) == "ShopKeyVaultContracts")
        #expect(placement.holder(1) == "ShopKeyVaultContracts1")
        #expect(placement.placed("Shop.`Key Vault`.API.Orders").text == "ShopKeyVaultContracts1.Orders")
    }

    @Test
    func `nothing has no group, and what has no size joins the next`() {
        #expect(Output.grouped([Int](), within: 1) { $0 } == [])
        #expect(Output.grouped([0, 0, 2, 0, 2], within: 1) { $0 } == [[0, 0, 2], [0, 2]])
    }

    @Test
    func `types stand above those they name, and the failure in the topmost layer`() {
        let layers = Output.Layers(
            ["Support": "", "Types.A": "let b: Shop.B", "Types.B": "let c: Shop.C?, Mall.Shop.A", "Types.C": "let text: String", "Other": "Shop.A"],
            of: "Shop",
            within: 0
        )
        #expect(layers.names == ["Shop Types 1", "Shop Types 2", "Shop Types"])
        #expect(["C", "B", "A", "Failure", "None"].map(layers.layer) == [0, 1, 2, 2, 0])
        #expect(layers.used(in: "let count: Int") == [])
        #expect(layers.used(in: "extension Shop {}") == [0])
        #expect(layers.used(above: "throws(Shop.Failure) -> Shop.B, Shop.None") == [1, 2])
    }

    @Test
    func `types that name each other share a layer, which stands above what they use`() {
        let layers = Output.Layers(
            ["Types.B": "Shop.A Shop.C", "Types.A": "Shop.B Shop.A", "Types.C": "let text: String", "Types.D": "Shop.A"],
            of: "Shop",
            within: 1
        )
        #expect(["C", "A", "B", "D"].map(layers.layer) == [0, 1, 1, 2])
    }

    @Test
    func `a step depends on the steps of each path above it`() {
        let path = String(repeating: "x", count: 10)
        let steps = Output.Steps(["Path": path, "Path.A": path, "Path.A.B": path, "API": path], of: "Shop", within: 10)
        #expect(steps.names == ["Shop Calls 1", "Shop Calls 2", "Shop"])
        #expect(["Path", "Path.A", "Path.A.B", "API"].map(steps.step) == ["Shop Calls 1", "Shop Calls 2", "Shop", "Shop Calls 1"])
        #expect(steps.above("Path.A.B") == ["Shop Calls 1", "Shop Calls 2"])
        #expect(steps.above("Path") == [])
        #expect(steps.above("API.Orders") == [])
    }

    @Test(arguments: [
        ("public func made(by value: Shop.B) throws(Shop.Failure)", "import Shop_Types_1"), ("public func made(by value: Shop.A)", "public import Shop_Types_1"),
        ("public func failed() throws(Shop.Failure) {}\nprivate static func made(by value: Shop.B)", "import Shop_Types_1"),
    ])
    func `a step passes on what its signatures name, and imports for itself what only its bodies name`(_ made: String, _ below: String) throws {
        var output = try `OpenAPI Interface Tests`.output(paths: "{}")
        let type = String(repeating: " ", count: 4_000)
        output.types = ["Types.A": "extension Shop {\n    struct A {}\n}\n//\(type)\n", "Types.B": "extension Shop {\n    struct B { let a: Shop.A }\n}\n//\(type)\n"]
        output.contracts = [
            "API": "extension Shop {\n    public struct API {}\n}\n",
            "API.Orders": "extension Shop.API {\n    public struct Orders {}\n}\n//\(type)\n",
            "API.Items": "extension Shop.API {\n    public struct Items {}\n}\n//\(type)\n",
            "Path": """
            extension Shop {
                public var orders: Shop.API.Orders { Shop.API.Items(Shop.A.self) }
                \(made) {
                    return
                }
            }

            """,
        ]
        let modules = output.modules(files: 1, types: 4_000, contracts: 4_100)
        #expect(modules.map(\.name) == ["Shop Types 1", "Shop Types", "Shop Contracts 1", "Shop Contracts 2", "Shop"])
        let text = try #require(modules.last?.files["Contracts.1"])
        #expect(
            text.split(separator: "\n").filter { $0.contains("import ") }.map { String($0) } == [
                "public import Shop_Contracts_1", "import Shop_Contracts_2", below,
            ]
        )
        #expect(text.contains("    public var orders: ShopContracts1.Orders { ShopContracts2.Items(Shop.A.self) }\n"))
    }

    @Test(arguments: [("@Interface(.concrete)\n    ", []), ("", ["import Shop_Contracts_1"])])
    func `an interface imports publicly the next module of the areas beneath it, which passes on those it is built on`(_ macro: String, _ deepest: [String]) throws {
        var output = try `OpenAPI Interface Tests`.output(paths: "{}")
        let filler = String(repeating: " ", count: 4_000)
        output.contracts = [
            "API": "extension Shop {\n    public struct API {}\n}\n",
            "API.Orders": "extension Shop.API {\n    @Interface(.concrete)\n    public struct Orders {}\n}\n",
            "API.Orders.Items": "extension Shop.API.Orders {\n    @Interface(.concrete)\n    public struct Items {}\n}\n//\(filler)\n",
            "API.Orders.Items.Parts": "extension Shop.API.Orders.Items {\n    \(macro)public struct Parts {}\n}\n//\(filler)\n",
        ]
        let modules = output.modules(files: 1, types: 4_000, contracts: 4_100)
        let root = try #require(modules.last?.files["Contracts.1"])

        #expect(root.split(separator: "\n").filter { $0.contains("import ") }.map(String.init) == deepest + ["public import Shop_Contracts_2"])
        let exports = modules.first { $0.name == "Shop Contracts 2" }?.files["Exports"]
        #expect(exports?.contains("@_exported public import Shop_Contracts_1\n") == deepest.isEmpty)
    }

    @Test
    func `an interface does not import publicly the module of an area that another of its own module holds`() throws {
        var output = try `OpenAPI Interface Tests`.output(paths: "{}")
        let filler = String(repeating: " ", count: 4_000)
        output.contracts = [
            "API": "extension Shop {\n    @Interface(.concrete)\n    public struct API {}\n}\n",
            "API.Orders": "extension Shop.API {\n    @Interface(.concrete)\n    public struct Orders {}\n}\n",
            "API.Orders.Items": "extension Shop.API.Orders {\n    @Interface(.concrete)\n    public struct Items {}\n}\n//\(filler)\n",
        ]
        let files = try #require(output.modules(files: 2, types: 4_000, contracts: 4_050).last?.files)
        let imports = try ["public struct API", "public struct Orders"].map { text in
            let file = try #require(files.first { $0.element.contains(text) })
            return file.element.split(separator: "\n").filter { $0.contains("import Shop_Contracts") }.map(String.init)
        }

        #expect(imports == [["import Shop_Contracts_1"], ["public import Shop_Contracts_1"]])
    }

    @Test
    func `a smaller share of what a module of types holds gives more of them`() throws {
        var output = try `OpenAPI Interface Tests`.output(paths: "{}")
        output.types = [
            "Types.A": "extension Shop {\n    public struct A {}\n}\n//\(String(repeating: " ", count: 300_000))\n",
            "Types.B": "extension Shop {\n    public struct B {}\n}\n//\(String(repeating: " ", count: 300_000))\n",
        ]
        #expect(output.modules().map(\.name) == ["Shop Types", "Shop"])
        output.share = 50
        #expect(output.modules().map(\.name) == ["Shop Types 1", "Shop Types", "Shop"])
        output.share = 100
        #expect(output.modules().first?.files.names.filter { $0.hasPrefix("Types.") }.count == 2)
        output.limit = 1
        #expect(output.modules().first?.files.names.filter { $0.hasPrefix("Types.") }.count == 1)
    }

    @Test
    func `a smaller share of what a module of contracts holds gives more of them`() throws {
        var output = try `OpenAPI Interface Tests`.output(paths: "{}")
        let filler = "//\(String(repeating: " ", count: 500_000))\n"
        output.contracts = [
            "API": "extension Shop {\n    public struct API {}\n}\n",
            "API.Carts": "extension Shop.API {\n    public struct Carts {}\n}\n\(filler)",
            "API.Orders": "extension Shop.API {\n    public struct Orders {}\n}\n\(filler)",
        ]
        let whole = output.modules().count
        output.contractsShare = 50
        #expect(output.modules().count > whole)
    }

    @Test
    func `a module that only names a format in a value of an enumeration does not export it`() throws {
        var output = try `OpenAPI Interface Tests`.output(paths: "{}")
        func exports(_ line: String) throws -> Bool {
            output.types = ["Types.Kind": "import XML\n\nextension Shop {\n    public enum Kind {\n        \(line)\n    }\n}\n"]
            let module = try #require(output.modules().first)
            return module.files["Exports"]?.contains("import XML\n") == true
        }
        #expect(try !exports(#"case xml = "XML""#))
        #expect(try exports("case xml(XML)"))
    }

    @Test
    func `an area of half the limit keeps its request types, and a larger one gives them a module`() throws {
        var output = try `OpenAPI Interface Tests`.output(paths: "{}")
        let text = "extension Shop.API.Orders {\n    public enum Request {}\n}\n\nextension Shop.API.Orders.Request {\n    public struct Get {}\n}\n"
        output.contracts = ["API": "extension Shop {\n    public struct API {}\n}\n", "API.Orders": text]
        output.requests = ["API.Orders": "Request"]
        func areas(_ limit: Int) -> [Bool] {
            output.modules(files: 60, types: 1_000_000, contracts: limit).map { $0.files.contains { $0.element.contains("public struct Get") } }
        }
        let whole = output.modules(files: 60, types: 1_000_000, contracts: text.utf8.count * 2)
        #expect(whole.map(\.files.names) == [["Support"], ["Exports", "Contracts", "Contracts.1", "Contracts.2"]])
        #expect(areas(text.utf8.count * 2) == [false, true])
        #expect(areas(text.utf8.count) == [false, true, false])
    }

    @Test(arguments: [["A", "Z"], ["Z", "A"]])
    func `types of one height stand in the order of their names, however they were described`(_ order: [String]) {
        var types: OpenAPI.Map<String> = [:]
        for name in order { types["Types.\(name)"] = "Shop.A Shop.Z" }
        types["Types.M"] = "let text: String"
        let layers = Output.Layers(types, of: "Shop", within: 1)
        #expect(["A", "Z", "M"].map(layers.layer) == [0, 0, 1])
    }

    @Test(arguments: [(nil, ["public import Shop_Calls_1"]), ("Shop Publications", ["public import Shop_Calls_1", "public import Shop_Publications"])])
    func `a step takes the namespace from the step below, unless another package declares it`(_ outer: String?, _ imports: [String]) throws {
        var output = try `OpenAPI Interface Tests`.output(paths: "{}", profile: .init(namespace: "Shop", outer: outer))
        output.contracts = ["Path": "extension Shop {\n    struct Path {}\n}\n", "Path.A": "extension Shop.Path {\n    struct A {}\n}\n"]
        let step = output.modules(files: 1, types: 1_000_000, contracts: 1_000_000, calls: 1)[2]
        let text = try #require(step.files["Contracts.1"])
        #expect(text.split(separator: "\n").filter { $0.contains("import ") }.map { String($0) } == imports)
    }

    @Test
    func `a step that names a type imports the package that declares the namespace, too`() throws {
        var output = try `OpenAPI Interface Tests`.output(paths: "{}", profile: .init(namespace: "Shop", outer: "Shop Publications"))
        output.types = ["Types.A": "extension Shop {\n    struct A {}\n}\n"]
        output.contracts = ["Path": "extension Shop {\n    func made(by value: Shop.A)\n}\n"]
        let text = try #require(output.modules().last?.files["Contracts.1"])
        #expect(text.hasPrefix("public import Shop_Publications\npublic import Shop_Types\n\nextension Shop {\n"))
    }

    @Test
    func `without a contract the last module only exports the types`() throws {
        var output = try `OpenAPI Interface Tests`.output(paths: "{}")
        output.contracts = [:]
        #expect(output.modules().last?.files.names == ["Exports"])
    }

    @Test
    func `only a whole name of an area takes the name of its module`() {
        let placement = Output.Placement(["API": 1, "API.Orders": 5, "API.Orders.Notes": 5], of: "Shop", within: 5)
        #expect(placement.count == 2)
        #expect(placement.modules == ["API": 0, "API.Orders": 2, "API.Orders.Notes": 1])
        let text = placement.placed("Shop.API Shop.API.Orders.Get Shop.API.Orders.Notes MyShop.API Mall.Shop.API Shop.APIs")
        #expect(text.text == "ShopContracts.API ShopContracts2.Orders.Get ShopContracts1.Orders.Notes MyShop.API Mall.Shop.API Shop.APIs")
        #expect(text.modules == [0, 1, 2])
        #expect(placement.placed("").text.isEmpty)
        #expect(Output.Placement(["API": 1, "API.Orders": 5], of: "Shop", within: 6).count == 0)
    }

    @Test
    func `without contracts every name stays in the root`() {
        let placement = Output.Placement([:], of: "Mall.Shop", within: 5)
        #expect(placement.count == 0 && placement.modules.isEmpty)
        #expect(placement.placed("Mall.Shop.API.Orders").text == "MallShopContracts.API.Orders")
    }

    @Test
    func `a module passes on the modules whose types its public lines name`() {
        func passed(_ lines: String, importing imported: Set<String>) -> Set<String> {
            Output.Surface([lines]).modules(importing: imported, formats: Self.formats)
        }
        #expect(passed("    public var octets: [Byte] {", importing: ["Byte", "Form"]) == ["Byte"])
        #expect(passed("    let octets: [Byte]\n    case .open(JSON)\n    case \"JSON\"", importing: ["Byte"]) == [])
        #expect(passed("    public typealias Whole = JSON", importing: []) == ["JSON"])
        #expect(passed("    public let a: JSONValue, b: MyJSON, c: My.JSON, d: JSON.Value, e: JSON::A", importing: []) == [])
        #expect(passed("    case text(XML)", importing: []) == ["XML"])
        #expect(passed("    public let day: Coder::Coder.Text<Day>", importing: ["JSON_Day", "Form_Day"]) == ["Day", "Coder", "JSON", "JSON_Day"])
        #expect(passed("    public let day: Coder::Coder.Text<Day>", importing: ["Form_Day"]) == ["Day", "Coder", "Form", "Form_Day"])
        #expect(passed("    public let day: Coder::Coder.Text<Day>", importing: []) == ["Day", "Coder"])
        #expect(passed("    public let count: Coder::Coder.Text<Int64>", importing: ["JSON"]) == ["Coder", "JSON"])
        #expect(passed("    public let count: Coder::Coder.Text<Int64>", importing: ["HTTP_Router_Form"]) == ["Coder", "Form"])
        #expect(passed("    public let count: Coder::Coder.Text<Int64>", importing: []) == ["Coder"])
        #expect(passed("    public let path: Coder::Coder.Text<Template>", importing: []) == ["Coder"])
    }

    @Test
    func `a type that several modules of contracts use stands with the lowest types, and one that one module uses stands there`() throws {
        var output = try `OpenAPI Interface Tests`.output(paths: `OpenAPI Interface Tests`.areas, profile: .init(namespace: "Shop", outer: "Shop Publications"))
        let joined = "public import Shop_Publications\n\nextension Shop {\n    public struct Joined<Value> {}\n}\n"
        output.apart = ["Joined": "import Byte\npublic import JSON\nimport XML\n\nextension Shop {}\n"]
        #expect(output.modules()[0].files["Joined"] == "import Byte\npublic import JSON\npublic import Shop_Publications\nimport XML\n\nextension Shop {}\n")
        output.apart = ["Joined": "extension Shop {}\n"]
        #expect(output.modules()[0].files["Joined"] == "public import Shop_Publications\n\nextension Shop {}\n")
        output.apart = ["Joined": joined]
        let unused = output.modules()
        #expect(unused[0].files["Joined"] == joined)
        #expect(unused[1].files["Joined"] == nil)

        output.contracts["API.Items"] = output.contracts["API.Items"].map { $0 + "\nextension Shop {\n    typealias Items = Shop.Joined<Int>\n}\n" }
        output.apart = ["Joined": "extension Shop {\n    public struct Joined<Value> {}\n}\n"]
        let used = output.modules()
        #expect(used[0].files["Joined"] == nil)
        #expect(used[1].files["Joined"] == joined)
    }

    @Test
    func `a stream of values takes the module of its type, and a streamed reply the module of streams`() {
        let values = OpenAPI.Generator.Support.file("extension Shop {\n    public func values() -> Async.Sequence.Witness<Int, Never> {}\n}\n", formats: [])
        #expect(values.hasPrefix("public import Async_Sequence\n\n"))
        let reply = OpenAPI.Generator.Support.file("extension Shop {\n    public static var stream: HTTP.Reply.Stream { .lines }\n}\n", formats: [])
        #expect(reply.contains("public import HTTP_Router_Stream\n"))
    }

    @Test
    func `a file that needs no module has no import`() throws {
        var output = try `OpenAPI Interface Tests`.output(paths: "{}")
        output.types = ["Types.Order": "\n\nextension Shop {\n    public struct Order {}\n}\n\n"]
        #expect(output.modules()[0].files["Types.1"] == "extension Shop {\n    public struct Order {}\n}\n")
    }

    @Test
    func `a route counts its list of steps, its long words and its fixed parts, and nothing between quotes opens one`() {
        let text = """
            extension Shop.Orders: HTTP.Operation {
                @HTTP.Route<Shop.Orders> static var route {
                    "identifiers-of-orders/open"
                    HTTP.Body.Octets(type: "a-type-of-more-letters", subtype: "zip")
                    HTTP.Body.Octets(
                        type: "a-type-of-more-letters")
                    HTTP.Query(marks: ["a)"], in: .dotted)
                    Shop.Name("{(")
                }
            }
            """
        let counted = OpenAPI.Generator.Output.counted([.init(name: "Shop", files: ["Contracts": text]), .init(name: "None", files: [:])])
        #expect(counted.map(\.name) == ["Shop"])
        #expect(counted[0].files["Routes Tests"]?.contains("Self.record(\"Shop.Orders.route\", expected: ") == true)
        #expect(counted[0].files["Routes Tests"]?.contains("expected: 6)") == true)
    }

    @Test(arguments: [" ", "\n        "])
    func `a reply of bytes counts the long words of its media type, also where its type stands on lines of its own`(space: String) {
        let text = """
            extension Shop.Orders: HTTP.Operation {
                public static var reply:\(space)HTTP.Reply.Answer<HTTP.Reply.Octets, Shop.Failure.Refusal> {
                    .init(HTTP.Reply.Octets(type: "application", subtype: "vnd.apache.arrow.stream"), or: Shop.Failure.refusal)
                }
            }
            """
        let counted = OpenAPI.Generator.Output.counted([.init(name: "Shop", files: ["Contracts": text])])
        #expect(counted.first?.files["Routes Tests"]?.contains("Shop.Orders.reply\", expected: 1)") == true)
    }

    @Test(arguments: ["XML.Coder(XML.Member(XML.Tag(\"A\"), Shop.A.markup, within: body))", "XML.Coder(\n            XML.Member(\n                XML.Tag(\"A\"), Shop.A.markup, within: body))"])
    func `a reply in an envelope has one count, on one line or on several`(coder: String) {
        let text = """
            extension Shop.Orders: HTTP.Operation {
                public static var reply: HTTP.Reply.Answer<HTTP.Reply.XML<Shop.A>, Shop.Failure.Refusal> {
                    .init(HTTP.Reply.XML(\(coder), as: envelope), or: Shop.Failure.refusal)
                }
            }
            """
        let counted = OpenAPI.Generator.Output.counted([.init(name: "Shop", files: ["Contracts": text])])
        #expect(counted.first?.files["Routes Tests"]?.contains("Shop.Orders.reply\", expected: 8)") == true)
    }

    @Test(arguments: [
        ("XML.Coder(XML.Member(XML.Tag(\"A\"), Shop.A.markup)", "Self.record(\"Shop.Orders.reply\", expected: 5)"),
        ("Shop.A.coder, within: body", "Self.record(\"Shop.Orders.reply\", expected: 5)"),
        ("Shop.A.coder", nil),
    ])
    func `a reply in XML counts its envelope and its coder, and one that states neither allocates nothing`(coder: String, expected: String?) throws {
        let text = """
            extension Shop.Orders: HTTP.Operation {
                public static var reply: HTTP.Reply.Answer<HTTP.Reply.XML<Shop.A>, Shop.Failure.Refusal> {
                    .init(HTTP.Reply.XML(\(coder), as: envelope), or: Shop.Failure.refusal)
                }
            }
            """
        let counted = OpenAPI.Generator.Output.counted([.init(name: "Shop", files: ["Contracts": text])])
        let written = try #require(counted.first?.files["Routes Tests"])
        if let expected { #expect(written.contains(expected)) } else { #expect(!written.contains("Shop.Orders.reply")) }
    }

    @Test
    func `a reply in JSON allocates nothing when it is made`() throws {
        let text = """
            extension Shop.Orders: HTTP.Operation {
                @HTTP.Route<Shop.Orders> static var route { "orders" }

                public static var reply: HTTP.Reply.Answer<HTTP.Reply.Coded<Shop.A>, Shop.Failure.Refusal> {
                    .init(HTTP.Reply.json(Shop.A.self), or: Shop.Failure.refusal)
                }
            }
            """
        let counted = OpenAPI.Generator.Output.counted([.init(name: "Shop", files: ["Contracts": text])])
        #expect(try #require(counted.first?.files["Routes Tests"]).contains("Shop.Orders.route"))
        #expect(counted.first?.files["Routes Tests"]?.contains("Shop.Orders.reply") == false)
    }

    @Test
    func `a type whose conformances stand on the next lines is counted by its name`() {
        let text = """
            extension Shop.Orders:
                HTTP.Operation, Sendable
            {
                public static var reply: HTTP.Reply.Answer<HTTP.Reply.Octets, Shop.Failure.Refusal> {
                    .init(HTTP.Reply.Octets(type: "application", subtype: "vnd.apache.arrow.stream"), or: Shop.Failure.refusal)
                }
            }
            """
        let counted = OpenAPI.Generator.Output.counted([.init(name: "Shop", files: ["Contracts": text])])
        #expect(counted.first?.files["Routes Tests"]?.contains("Self.record(\"Shop.Orders.reply\", expected: 1)") == true)
    }

    @Test(arguments: [
        (#"HTTP.Body.json(Shop.Order.self, type: "application", subtype: "merge-patch+json")"#, 3),
        (#"HTTP.Body.json(Shop.Order.self, type: "application", subtype: "vnd.shop+json")"#, 2),
        (#"HTTP.Body.Coded(HTTP.Body.XML(Shop.Order.coder, as: "a-root-of-many-letters", type: "text", subtype: "xml"))"#, 2),
    ])
    func `a body's media type counts its long words, whatever the body is written with`(body: String, expected: Int) {
        let text = """
            extension Shop.Orders: HTTP.Operation {
                @HTTP.Route<Shop.Orders> static var route {
                    "orders"
                    \(body)
                }
            }
            """
        let counted = OpenAPI.Generator.Output.counted([.init(name: "Shop", files: ["Contracts": text])])
        #expect(counted[0].files["Routes Tests"]?.contains("expected: \(expected))") == true)
    }

    @Test
    func `the shapes of a type the generator adds are counted, with the trail they take`() throws {
        let text = """
            extension Shop.Joined.Fields {
                public var shape: Form.Shape {
                    var trail = Form.Shape.Trail()
                    return shape(in: &trail)
                }

                public func shape(in trail: inout Form.Shape.Trail) -> Form.Shape { .array(Element.fields.shape(in: &trail), .joined(by: ",")) }
            }

            extension Shop.Encoded.Fields {
                public var shape: Form.Shape { String.fields.shape }

                public func serialize(_ output: borrowing Shop.Encoded<Value>, into buffer: inout Form.Node) throws(Form.Error) {
                    do throws(JSON.Error) {
                        buffer = .value(try output.value.json.serialize())
                    } catch {
                        throw .invalid(path: [], value: "\\(Value.self)", expected: "a value that has JSON")
                    }
                }
            }

            extension Shop {
                public struct Indirect<Value: Hashable & Sendable & JSON.Coded>: Hashable, Sendable, JSON.Coded {
                    private var storage: [Value]

                    public init(_ value: Value) { storage = [value] }
                }
            }

            extension Shop.Indirect.Codec {
                public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Shop.Indirect<Value> { .init(try Value.coder.parse(&input)) }
            }
            """
        let modules = OpenAPI.Generator.Output.counted([.init(name: "Shop", files: ["Joined": text])])
        let counted = try #require(modules.first?.files["Routes Tests"])
        #expect(counted.contains("import Form\n"))
        #expect(counted.contains("Self.record(\"Shop.Joined.Fields.shape\", expected: 2)"))
        #expect(counted.contains("var trail = Form.Shape.Trail()"))
        #expect(counted.contains("Self.record(\"Shop.Joined.Fields.shape(in:)\", expected: 2)"))
        #expect(counted.contains("Self.record(\"Shop.Encoded.Fields.shape\", expected: 1)"))
        #expect(counted.contains("Self.record(\"Shop.Encoded.Fields.serialize(_:into:)\", expected: 1)"))
        #expect(counted.contains("Self.record(\"Shop.Joined.Fields.parse(_:)\", expected: 3)"))
        #expect(counted.contains("Self.record(\"Shop.Indirect.init(_:)\", expected: 1) { Benchmark.consume(Shop.Indirect<Swift.Int64>(1)) }"))
        #expect(counted.contains("import Byte\n"))
        #expect(counted.contains("import JSON\n"))
        #expect(counted.contains("Self.record(\"Shop.Indirect.Codec.parse(_:)\", expected: 1)"))
        #expect(counted.contains("let joined: Shop.Joined<Swift.Int64> = [1, 2]"))
        #expect(counted.contains("Self.record(\"Shop.Joined.Fields.serialize(_:into:)\", expected: 0)"))
    }

    @Test
    func `a type under a namespace with a space in a word is counted by its whole name`() throws {
        let text = """
            extension Shop.`Key Vault` {
                public struct Indirect<Value: Hashable & Sendable & JSON.Coded>: Hashable, Sendable, JSON.Coded {
                    private var storage: [Value]

                    public init(_ value: Value) { storage = [value] }
                }
            }

            extension Shop.`Key Vault`.Indirect.Codec {
                public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Shop.`Key Vault`.Indirect<Value> { .init(try Value.coder.parse(&input)) }
            }
            """
        let modules = OpenAPI.Generator.Output.counted([.init(name: "Shop", files: ["Joined": text])])
        let counted = try #require(modules.first?.files["Routes Tests"])
        #expect(counted.contains("Benchmark.consume(Shop.`Key Vault`.Indirect<Swift.Int64>(1))"))
        #expect(counted.contains("Self.record(\"Shop.`Key Vault`.Indirect.Codec.parse(_:)\", expected: 1)"))
    }

    @Test
    func `the reading and the writing of a choice are counted`() throws {
        let text = """
            extension Shop.Alternatives: JSON.Coding {
                public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Output { try read(try JSON.coder.parse(&input)) }

                public func serialize(_ output: borrowing Output, into buffer: inout Buffer) throws(JSON.Error) {
                    JSON.Encode.encode(try write(copy output).value, into: &buffer)
                }
            }

            extension Shop {
                public struct Indirect<Value: Hashable & Sendable & JSON.Coded>: Hashable, Sendable, JSON.Coded {
                    public init(_ value: Value) { storage = [value] }
                }
            }

            extension Shop.Indirect.Codec {
                public func serialize(_ output: borrowing Shop.Indirect<Value>, into buffer: inout Buffer) throws(JSON.Error) {
                    try Value.coder.serialize(output.value, into: &buffer)
                }
            }
            """
        let modules = OpenAPI.Generator.Output.counted([.init(name: "Shop", files: ["Support": text])])
        let counted = try #require(modules.first?.files["Routes Tests"])
        #expect(counted.contains("import Byte\n"))
        #expect(counted.contains("import JSON\n"))
        #expect(counted.contains("let coder = Shop.Alternatives<Swift.Int64>(read: { _ in 1 }, write: { _ in JSON.null })"))
        #expect(counted.contains("Self.record(\"Shop.Alternatives.parse(_:)\", expected: 0)"))
        #expect(counted.contains("var buffer = Shop.Alternatives<Swift.Int64>.Buffer()"))
        #expect(counted.contains("Self.record(\"Shop.Alternatives.serialize(_:into:)\", expected: 0)"))
        #expect(counted.contains("let value = Shop.Indirect<Swift.Int64>(1)"))
        #expect(counted.contains("Self.record(\"Shop.Indirect.Codec.serialize(_:into:)\", expected: 0)"))
    }

    @Test
    func `fifty calls are counted in one test`() {
        let routes = (1...51).map { "extension Shop.R\($0): HTTP.Operation {\n}\n" }.joined()
        let text = OpenAPI.Generator.Output.counted([.init(name: "Shop", files: ["Contracts": routes])])[0].files["Routes Tests"]
        let tests = text?.components(of: "func `Routes ") ?? []
        #expect(tests.map { $0.ranges(of: "Self.record(").count } == [0, 50, 1])
    }
}

extension String {

    fileprivate func components(of separator: String) -> [Substring] { split(separator: separator, omittingEmptySubsequences: false) }

    @Test
    func `a step imports for itself what only its bodies and its private lines name`() throws {
        var output = try `OpenAPI Interface Tests`.output(paths: "{}")
        let filler = String(repeating: " ", count: 4_000)
        output.types = ["Types.A": "extension Shop {\n    struct A {}\n}\n//\(filler)\n", "Types.B": "extension Shop {\n    struct B { let a: Shop.A }\n}\n//\(filler)\n"]
        output.contracts = [
            "API": "extension Shop {\n    public struct API {}\n}\n",
            "API.Orders": "extension Shop.API {\n    public struct Orders {}\n}\n//\(filler)\n",
            "API.Items": "extension Shop.API {\n    public struct Items {}\n}\n//\(filler)\n",
        ]
        func imports(_ line: String) throws -> [Substring] {
            output.contracts["Path"] = "extension Shop {\n    \(line)\n}\n"
            let files = output.modules(files: 60, types: 4_000, contracts: 4_100).last?.files.map(\.element) ?? []
            return try #require(files.first { $0.contains(" made") }).split(separator: "\n").filter { $0.contains("import ") && $0.contains("_1") }
        }

        #expect(try imports("public var made: Int { Shop.API.Orders.count }") == ["import Shop_Contracts_1"])
        #expect(try imports("private func made(by value: Shop.API.Orders)") == ["import Shop_Contracts_1"])
        #expect(try imports("private func made(by value: Shop.A)") == ["import Shop_Types_1"])
        #expect(try imports("public func made(by value: Shop.API.Orders)") == ["public import Shop_Contracts_1"])
    }

    @Test
    func `a route whose body stands in an envelope has one count, on one line or on several`() {
        let count = { (coder: String) in
            let text = "extension Shop.Orders: HTTP.Operation {\n    @HTTP.Route<Shop.Orders> static var route {\n        HTTP.Body.Coded(\n\(coder)\n        )\n    }\n}"
            return OpenAPI.Generator.Output.counted([.init(name: "Shop", files: ["Contracts": text])])
        }
        let whole = count("            XML.Coder(XML.Member(XML.Tag(\"A\"), Shop.A.markup, within: body))")

        #expect(whole.first?.files["Routes Tests"]?.contains("Shop.Orders.route\", expected: 9)") == true)
        #expect(count("            XML.Coder(\n                XML.Member(\n                    XML.Tag(\"A\"), Shop.A.markup, within: body))") == whole)
    }
}
