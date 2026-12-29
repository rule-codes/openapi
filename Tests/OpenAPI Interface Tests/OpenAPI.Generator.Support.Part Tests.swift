import Testing

@testable import OpenAPI_Interface

@Suite struct `OpenAPI.Generator.Support.Part Tests` {

    @Test(arguments: OpenAPI.Generator.Support.Part.allCases)
    func `each helper declares its type or its function in the namespace`(part: OpenAPI.Generator.Support.Part) {
        let text = part.text("Mall")

        if let type = part.type {
            #expect(text.contains("public struct \(type)<") || text.contains("public enum \(type)<"))
        } else {
            #expect(text.contains("public static func \(part.function)") || text.contains("public static func \(part.function.dropLast())<"))
        }
        #expect(text.hasPrefix("extension Mall {\n"))
    }

    @Test
    func `the two functions have their own names`() {
        #expect(OpenAPI.Generator.Support.Part.has.function == "has(")
        #expect(OpenAPI.Generator.Support.Part.read.function == "read(")
    }
}
