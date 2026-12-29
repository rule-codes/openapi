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
