import Testing

@testable import OpenAPI_Interface

@Suite struct `OpenAPI.Generator.Name Tests` {}

extension `OpenAPI.Generator.Name Tests` {

    typealias Name = OpenAPI.Generator.Name

    @Test(arguments: [
        ("order_id", "orderId", "OrderId"), ("***", "empty", "Empty"), ("-1", "minusOne", "MinusOne"), ("5-1", "_51", "_51"), ("a-1", "a1", "A1"),
        ("+1", "plusOne", "PlusOne"), ("URLPath", "urlPath", "URLPath"), ("UTF8", "utf8", "UTF8"), ("a.B c", "aBC", "ABC"),
    ])
    func `a text of the vendor gives the name of a property and of a type`(text: String, property: String, type: String) {
        #expect(Name(text) == Name(property: property, type: type))
    }

    @Test
    func `the word self is written apart as an argument, a parameter, a local and a member`() {
        #expect(Name.argument("`self`") == "self")
        #expect(Name.parameter("`self`") == "self _self")
        #expect(Name.local("`self`") == "_self")
        #expect(Name.member("`self`") == "self.`self`")
        #expect(Name.argument("`inout`") == "`inout`")
        #expect(Name.argument("`in`") == "in")
        #expect(Name.member("id") == "id")
    }

    @Test
    func `an identifier begins with no number and holds letters, numbers and low lines`() {
        #expect(["a", "_1", "aB_2"].allSatisfy(Name.isIdentifier))
        #expect(!["", "1a", "a-b", "é"].contains(where: Name.isIdentifier))
    }
}

extension `OpenAPI.Generator.Name Tests` {

    @Test
    func `a type within another takes no name that its coding, its holder or its namespace has`() {
        let common: Set<String> = ["Self", "Type", "Protocol", "Swift", "Shop", "Order"]

        #expect(Name.Clash.nested(in: "Shop.Order", .json) == common.union(["Coder", "Codec"]))
        #expect(Name.Clash.nested(in: "Shop.Order", .xml) == common)
        #expect(Name.Clash.nested(in: "Shop.Order", .form(.repeated)) == common.union(["Fields"]))
        #expect(Name.Clash.types(of: "Mall.Shop").contains("Mall") && !Name.Clash.types(of: "Mall.Shop").contains("Shop"))
    }

    @Test
    func `a case takes no name of the value that codes it`() {
        #expect(Name.Clash.cases(.json) == ["coder"])
        #expect(Name.Clash.cases(.xml) == ["markup"])
        #expect(Name.Clash.cases(.form(.repeated)) == ["fields"])
    }

    @Test
    func `beside a call that is a function more names are taken`() {
        #expect(["input", "output", "request"].allSatisfy(Name.Clash.calls(besideRun: true).contains))
        #expect(!["input", "output", "request"].contains(where: Name.Clash.calls(besideRun: false).contains))
        #expect(Name.Clash.calls(besideRun: false).contains("any"))
    }

    @Test
    func `a text without letters and numbers has no name`() {
        #expect(Name.isEmpty("-*"))
        #expect(!Name.isEmpty("a"))
    }
}
