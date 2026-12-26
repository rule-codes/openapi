extension OpenAPI.Generator.Output {

    public static func counted(_ modules: [Module]) -> [Module] {
        modules.compactMap { module in
            let calls = module.files.flatMap { routes(in: $0.element) + replies(in: $0.element) }
            guard !calls.isEmpty else { return nil }
            return Module(name: module.name, files: ["Routes Tests": text(calls, of: module.name)])
        }
    }

    private static let answering = [": HTTP.Operation {", ": HTTP.Acknowledged {", ": HTTP.Streaming {", ": HTTP.Headed {"]

    private static func routes(in text: String) -> [(name: String, count: Int)] {
        var routes: [(name: String, count: Int)] = []
        var isRoute = false
        var isDotted = false
        for line in text.replacing("HTTP::HTTP.", with: "HTTP.").split(separator: "\n") {
            if line.hasPrefix("extension "), answering.contains(where: line.hasSuffix) {
                routes.append((line.dropFirst("extension ".count).prefix { $0 != ":" } + ".route", 1))
                isDotted = false
            } else if line.contains(OpenAPI.Generator.Coverage.Route.opening) {
                isRoute = line.hasSuffix("{")
            } else if line == "    }" {
                isRoute = false
            } else if isRoute, line.drop(while: \.isWhitespace).first == "\"", let last = routes.indices.last {
                routes[last].count += 1 + split(line.drop(while: \.isWhitespace).filter { $0 != "\"" })
            } else if isRoute, line.contains("HTTP.Segments.Except("), let last = routes.indices.last {
                routes[last].count += 1
            } else if isRoute, let last = routes.indices.last {
                routes[last].count += media(line)
                isDotted = isDotted || line.contains("in: .dotted")
                if isDotted, line.contains("marks: [\"") { routes[last].count += 1 }
            }
        }
        return routes
    }

    private static func replies(in text: String) -> [(name: String, count: Int)] {
        var replies: [(name: String, count: Int)] = []
        var owner = ""
        var isMarkup = false
        for line in text.replacing("HTTP::HTTP.", with: "HTTP.").split(separator: "\n") {
            if line.hasPrefix("extension ") {
                owner = String(line.dropFirst("extension ".count).prefix { $0 != ":" })
            } else if line.contains(" static var reply: ") {
                isMarkup = line.contains(" static var reply: HTTP.Reply.Answer<HTTP.Reply.XML<")
            } else if line == "    }" {
                isMarkup = false
            } else if isMarkup, line.contains("within: ") {
                replies.append((owner + ".reply", 5))
            }
        }
        return replies
    }

    private static func split(_ run: some StringProtocol) -> Int {
        let words = run.split(separator: "/")
        return words.count > 1 ? words.count { $0.utf8.count > 15 } : 0
    }

    private static func media(_ line: some StringProtocol) -> Int {
        guard line.contains("HTTP.Body.Octets(type: ") else { return 0 }
        return line.split(separator: "\"").enumerated().count { $0.offset % 2 == 1 && $0.element.utf8.count > 15 }
    }

    private static func text(_ calls: [(name: String, count: Int)], of module: String) -> String {
        let imports = ["Benchmark", "Testing", imported(module)].sorted()
        let lines = calls.map { "        Self.record(\"\($0.name)\", expected: \($0.count)) { Benchmark.consume(\($0.name)) }\n" }
        var tests: [String] = []
        for start in stride(from: 0, to: lines.count, by: 50) {
            let number = start / 50 + 1
            tests.append(
                "    @Test\n    func `Routes \(number)`() {\n" + lines[start..<min(start + 50, lines.count)].joined() + "    }\n"
            )
        }
        let text =
            imports.map { "import \($0)\n" }.joined() + "\nextension Allocations {\n" + tests.joined(separator: "\n") + "}\n"
        let indented = text.split(separator: "\n", omittingEmptySubsequences: false).dropLast()
            .map { $0.isEmpty ? "\n" : "    \($0)\n" }.joined()
        return OpenAPI.Generator.Layout().text("#if (os(macOS) || os(Linux)) && !DEBUG\n" + indented + "#endif\n")
    }

    static func imported(_ module: String) -> String {
        String(module.map { $0.isLetter || $0.isNumber ? $0 : "_" })
    }
}
