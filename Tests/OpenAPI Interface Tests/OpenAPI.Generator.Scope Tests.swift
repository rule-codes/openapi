import Testing

@testable import OpenAPI_Interface

@Suite struct `OpenAPI.Generator.Scope Tests` {

    @Test
    func `a vendor's type named Any leaves Swift's own after as`() {
        let scope = OpenAPI.Generator.Scope(["Any"])

        #expect(scope.text("public enum Any {}") == "public enum `Any` {}")
        #expect(scope.text("var value: Shop.Condition.Any") == "var value: Shop.Condition.`Any`")
        #expect(scope.text("\"month\": month as Any,") == "\"month\": month as Any,")
    }
}
