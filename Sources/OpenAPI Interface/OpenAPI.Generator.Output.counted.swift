extension OpenAPI.Generator.Output {

    public func counted() -> Module {
        let types = "\(namespace) Types"
        let imports = (["Benchmark", "Testing", Self.imported(module)] + (isOneModule ? [] : [Self.imported(types)])).sorted()
        let calls = counts.map { "        Self.record(\"\($0.name)\", expected: \($0.element)) { Benchmark.consume(\($0.name)) }\n" }
        var tests: [String] = []
        for start in stride(from: 0, to: calls.count, by: 50) {
            let number = start / 50 + 1
            tests.append(
                "    @Test\n    func `Routes \(number)`() {\n" + calls[start..<min(start + 50, calls.count)].joined() + "    }\n"
            )
        }
        guard !tests.isEmpty else { return Module(name: module, files: [:]) }
        let text =
            imports.map { "import \($0)\n" }.joined() + "\nextension Allocations {\n" + tests.joined(separator: "\n") + "}\n"
        let indented = text.split(separator: "\n", omittingEmptySubsequences: false).dropLast()
            .map { $0.isEmpty ? "\n" : "    \($0)\n" }.joined()
        let file = "#if (os(macOS) || os(Linux)) && !DEBUG\n" + indented + "#endif\n"
        return Module(name: module, files: ["Routes": OpenAPI.Generator.Layout().text(file)])
    }

    static func imported(_ module: String) -> String {
        String(module.map { $0.isLetter || $0.isNumber ? $0 : "_" })
    }
}
