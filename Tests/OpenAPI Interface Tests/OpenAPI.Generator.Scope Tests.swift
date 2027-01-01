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

extension `OpenAPI.Generator.Scope Tests` {

    @Test(arguments: [
        ("var a: String", "var a: Swift.String"), ("struct String: JSON.Coded", "struct String: JSON::JSON.Coded"), ("Shop.String", "Shop.String"),
        ("`String`", "`String`"), ("import JSON", "import JSON"), ("@HTTP.Route<Input>", "@HTTP::HTTP.Route<Input>"),
        ("@Coded(keys: .snake)", "@JSON_Macros::Coded(keys: .snake)"), ("@Coded var a", "@Coded var a"), ("Coded(a)", "Coded(a)"),
        ("@Rest var other", "@JSON_Macros::Rest var other"), ("@String(a)", "@String(a)"), ("-> Async.Sequence.Witness<Int, Never>", "-> Async::Async.Sequence.Witness<Int, Never>"),
        (#""a String \" String" + String"#, #""a String \" String" + Swift.String"#),
    ])
    func `a name the vendor takes from Swift or a library is written with its module`(text: String, written: String) {
        #expect(OpenAPI.Generator.Scope(["Async", "String", "JSON", "HTTP", "Coded", "Rest", "Order"]).text(text) == written)
    }

    @Test
    func `the names a text declares are found by the word before them`() {
        #expect(OpenAPI.Generator.Scope.declared(in: "public struct A: B {\nextension Shop.C.D {\n    case a\nenum\n") == ["A", "D"])
    }
}
