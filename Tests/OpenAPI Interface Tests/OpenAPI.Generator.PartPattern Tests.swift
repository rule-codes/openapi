import Testing

@testable import OpenAPI_Interface

@Suite struct `OpenAPI.Generator.PartPattern Tests` {}

extension `OpenAPI.Generator.PartPattern Tests` {

    @Test(arguments: [
        ("{name}", "!part.isEmpty", 0), ("file_{key}", #"part.hasPrefix("file_")"#, 5), ("{key}.pdf", #"part.hasSuffix(".pdf")"#, 4),
        ("a{b}--{c}d", #"part.hasPrefix("a") && part.contains("--") && part.hasSuffix("d")"#, 4), ("a{b}-{c}", #"part.hasPrefix("a")"#, 2),
    ])
    func `the name of a part with placeholders is tested by what is fixed in it`(name: String, condition: String, weight: Int) {
        let pattern = OpenAPI.Generator.PartPattern(name)

        #expect(pattern?.condition(on: "part") == condition)
        #expect(pattern?.weight == weight)
    }

    @Test(arguments: ["file", "file{key", "", "a}b"])
    func `a name without a whole placeholder is no pattern`(name: String) {
        #expect(OpenAPI.Generator.PartPattern(name) == nil)
    }
}
