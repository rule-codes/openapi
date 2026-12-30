extension OpenAPI.Generator.Output {

    public static func counted(_ modules: [Module]) -> [Module] {
        modules.compactMap { module in
            let calls = module.files.flatMap { file in
                let lines = file.element.substituting("HTTP::HTTP.", with: "HTTP.").substituting("Form::Form.", with: "Form.").split(separator: "\n")
                return (routes(in: lines) + replies(in: lines)).map { Call(name: $0.name, count: $0.count) } + shapes(in: lines) + boxes(in: lines)
            }
            guard !calls.isEmpty else { return nil }
            return Module(name: module.name, files: ["Routes Tests": text(calls, of: module.name)])
        }
    }

    private static let answering = [": HTTP.Operation {", ": HTTP.Acknowledged {", ": HTTP.Streaming {", ": HTTP.Headed {"]

    private static func routes(in lines: [Substring]) -> [(name: String, count: Int)] {
        var routes: [(name: String, counts: [Int])] = []
        var open: (name: String, counts: [Int])?
        var isRoute = false
        var isDotted = false
        var part = ""
        var minimums: [Int] = []
        for line in lines {
            if line.hasPrefix("extension "), answering.contains(where: line.hasSuffix) {
                if let open { routes.append(open) }
                open = (extended(in: line) + ".route", [1])
                isDotted = false
            } else if line.contains(OpenAPI.Generator.Coverage.Route.opening) {
                isRoute = line.hasSuffix("{")
                part = ""
                minimums = []
            } else if isRoute, line == "    }" {
                open?.counts += checked(total(minimums))
                isRoute = false
            } else if isRoute {
                part += line.drop(while: \.isWhitespace)
                guard depth(of: part) <= 0 else { continue }
                let whole = part
                part = ""
                if whole.first == "\"" {
                    open?.counts += [1, split(whole.filter { $0 != "\"" })]
                } else if whole.contains("HTTP.Segments.Except(") {
                    open?.counts.append(1)
                } else {
                    open?.counts.append(media(whole))
                    open?.counts.append(enveloped(whole))
                    minimums.append(whole.ranges(of: ".minimum(").count)
                    isDotted = isDotted || whole.contains("in: .dotted")
                    if isDotted, whole.contains("marks: [\"") { open?.counts.append(1) }
                }
            }
        }
        if let open { routes.append(open) }
        return routes.map { ($0.name, total($0.counts)) }
    }

    private static func checked(_ minimums: Int) -> [Int] {
        guard minimums > 0 else { return [] }
        var lists = 1
        var rest = (minimums - 1) / 16
        while rest > 0 {
            rest /= 2
            lists += 1
        }
        return [minimums, lists]
    }

    private static func depth(of text: some StringProtocol) -> Int {
        let code = text.split(separator: "\"", omittingEmptySubsequences: false).enumerated()
            .filter { $0.offset.isMultiple(of: 2) }
            .map(\.element)
            .joined()
        return code.count { "([{".contains($0) } - code.count { ")]}".contains($0) }
    }

    private static func replies(in lines: [Substring]) -> [(name: String, count: Int)] {
        var replies: [(name: String, count: Int)] = []
        var owner = ""
        var isMarkup = false
        var isReply = false
        var reply = ""
        for line in lines {
            if line.hasPrefix("extension ") {
                owner = String(extended(in: line))
            } else if line.contains(" static var reply:") {
                isMarkup = line.contains(" static var reply: HTTP.Reply.Answer<HTTP.Reply.XML<")
                reply = ""
                isReply = true
            } else if isReply, line == "    }" {
                isReply = false
                let coded = reply.contains("XML.Coder(XML.Member(") ? enveloped(reply) : reply.contains("within: ") ? 5 : 0
                let count = isMarkup ? coded : reply.contains("HTTP.Reply.Octets(type: ") ? words(reply) : 0
                if count > 0 { replies.append((owner + ".reply", count)) }
            } else if isReply {
                reply += line.drop(while: \.isWhitespace)
            }
        }
        return replies
    }

    private static func shapes(in lines: [Substring]) -> [Call] {
        var calls: [Call] = []
        var owner: Substring?
        for line in lines {
            if line.hasPrefix("extension ") {
                owner = line.hasSuffix(".Fields {") ? line.dropFirst("extension ".count).dropLast(".Fields {".count) : nil
            } else if let owner, line.hasPrefix("    public var shape: Form.Shape {") {
                let boxes = line.hasSuffix("}") ? 1 : 2
                calls.append(.init(name: "\(owner).Fields.shape", count: boxes, body: "Benchmark.consume(\(owner)<Swift.Int64>.fields.shape)"))
            } else if let owner, line.hasPrefix("    public func shape(in trail: inout Form.Shape.Trail)") {
                calls.append(
                    .init(
                        name: "\(owner).Fields.shape(in:)",
                        count: 2,
                        body: "Benchmark.consume(\(owner)<Swift.Int64>.fields.shape(in: &trail))",
                        setup: ["var trail = Form.Shape.Trail()"],
                        imports: ["Form"]
                    )
                )
                if line.contains(".joined(by: ") { calls += joined(owner) }
            } else if let owner, line == "            buffer = .value(try output.value.json.serialize())" {
                calls.append(encoded(owner))
            }
        }
        return calls
    }

    private static func boxes(in lines: [Substring]) -> [Call] {
        var calls: [Call] = []
        var space: Substring = ""
        var type: Substring = ""
        var boxed: Set<Substring> = []
        for line in lines {
            if line.hasPrefix("extension ") {
                space = extended(in: line)
            } else if line.hasPrefix("    public struct ") {
                type = line.dropFirst("    public struct ".count).prefix { $0 != "<" && $0 != ":" }
            } else if line == "        public init(_ value: Value) { storage = [value] }" {
                boxed.insert("\(space).\(type)")
                calls.append(.init(name: "\(space).\(type).init(_:)", count: 1, body: "Benchmark.consume(\(space).\(type)<Swift.Int64>(1))"))
            } else if space.hasSuffix(".Codec"), line.hasPrefix("    public func parse(_ input: inout JSON.Span.Stream)"), line.contains("{ .init(try Value.") {
                calls.append(parsed(space.dropLast(".Codec".count)))
            } else if line == "    public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Output { try read(try JSON.coder.parse(&input)) }" {
                calls.append(chosen(space))
            } else if line == "    public func serialize(_ output: borrowing Output, into buffer: inout Buffer) throws(JSON.Error) {" {
                calls.append(
                    written(
                        "\(space).serialize(_:into:)",
                        by: "\(space)<Swift.Int64>(read: { _ in 1 }, write: { _ in JSON.null })",
                        into: "\(space)<Swift.Int64>.Buffer()",
                        value: "Swift.Int64(1)"
                    )
                )
            } else if space.hasSuffix(".Codec"), boxed.contains(space.dropLast(".Codec".count)), line.contains(", into buffer: inout Buffer) throws(JSON.Error)") {
                let owner = space.dropLast(".Codec".count)
                calls.append(
                    written(
                        "\(space).serialize(_:into:)",
                        by: "\(owner)<Swift.Int64>.coder",
                        into: "\(owner)<Swift.Int64>.Codec.Buffer()",
                        value: "\(owner)<Swift.Int64>(1)"
                    )
                )
            }
        }
        return calls
    }

    private static func parsed(_ owner: Substring) -> Call {
        let statements = [
            "let span = bytes.span",
            "var events = JSON.Span.Stream(span)",
            "do { Benchmark.consume(try \(owner)<Swift.Int64>.coder.parse(&events)) } catch {}",
        ]
        return .init(
            name: "\(owner).Codec.parse(_:)",
            count: 1,
            body: ([""] + statements.map { "                " + $0 } + ["            "]).joined(separator: "\n"),
            setup: ["let bytes = [Byte](utf8: \"1\")"],
            imports: ["Byte", "JSON"]
        )
    }

    private static func chosen(_ owner: Substring) -> Call {
        let statements = [
            "let span = bytes.span",
            "var events = JSON.Span.Stream(span)",
            "do { Benchmark.consume(try coder.parse(&events)) } catch {}",
        ]
        return .init(
            name: "\(owner).parse(_:)",
            count: 0,
            body: ([""] + statements.map { "                " + $0 } + ["            "]).joined(separator: "\n"),
            setup: [
                "let bytes = [Byte](utf8: \"1\")",
                "let coder = \(owner)<Swift.Int64>(read: { _ in 1 }, write: { _ in JSON.null })",
            ],
            imports: ["Byte", "JSON"]
        )
    }

    private static func written(_ name: String, by coder: String, into buffer: String, value: String) -> Call {
        .init(
            name: name,
            count: 0,
            body: "do { Benchmark.consume(try coder.serialize(value, into: &buffer)) } catch {}",
            setup: [
                "let coder = \(coder)",
                "let value = \(value)",
                "var buffer = \(buffer)",
                "buffer.reserveCapacity(64)",
            ],
            imports: ["JSON"]
        )
    }

    private static func encoded(_ owner: Substring) -> Call {
        .init(
            name: "\(owner).Fields.serialize(_:into:)",
            count: 1,
            body: "do { Benchmark.consume(try \(owner)<Swift.Int64>.fields.serialize(\(owner)(1), into: &node)) } catch {}",
            setup: ["var node = Form.Node.empty"],
            imports: ["Form"]
        )
    }

    private static func joined(_ owner: Substring) -> [Call] {
        [
            .init(
                name: "\(owner).Fields.parse(_:)",
                count: 3,
                body: "do { Benchmark.consume(try \(owner)<Swift.Int64>.fields.parse(&node)) } catch {}",
                setup: ["var node = Form.Node.value(\"1,2\")"],
                imports: ["Form"]
            ),
            .init(
                name: "\(owner).Fields.serialize(_:into:)",
                count: 0,
                body: "do { Benchmark.consume(try \(owner)<Swift.Int64>.fields.serialize(joined, into: &node)) } catch {}",
                setup: ["var node = Form.Node.empty", "let joined: \(owner)<Swift.Int64> = [1, 2]"],
                imports: ["Form"]
            ),
        ]
    }

    private static func split(_ run: some StringProtocol) -> Int {
        let words = run.split(separator: "/")
        return words.count > 1 ? words.count { $0.utf8.count > 15 } : 0
    }

    private static func media(_ part: some StringProtocol) -> Int {
        guard part.contains("HTTP.Body.") else { return 0 }
        return words(part)
    }

    private static func words(_ part: some StringProtocol) -> Int {
        part.split(separator: "type: \"").dropFirst().count { $0.prefix { $0 != "\"" }.utf8.count > 15 }
    }

    private static func enveloped(_ text: some StringProtocol) -> Int {
        var count = text.contains("parameters: [") ? 1 : 0
        if text.contains("XML.Coder(XML.Member(") { count += text.contains("within: ") ? 8 : 5 }
        return count
    }

    private static func text(_ calls: [Call], of module: String) -> String {
        let imports = Set(calls.flatMap(\.imports)).union(["Benchmark", "Testing", imported(module)]).sorted()
        let lines = calls.map(\.text)
        var tests: [String] = []
        var rest = ArraySlice(lines)
        var number = 0
        while !rest.isEmpty {
            number += 1
            tests.append("    @Test\n    func `Routes \(number)`() {\n" + rest.prefix(50).joined() + "    }\n")
            rest = rest.dropFirst(50)
        }
        let text =
            imports.map { "import \($0)\n" }.joined() + "\nextension Allocations {\n" + tests.joined(separator: "\n") + "}\n"
        let indented = text.split(separator: "\n", omittingEmptySubsequences: false).dropLast()
            .map { $0.isEmpty ? "\n" : "    \($0)\n" }.joined()
        return OpenAPI.Generator.Layout().text("#if (os(macOS) || os(Linux)) && !DEBUG\n" + indented + "#endif\n")
    }

    static func extended(in line: Substring) -> Substring {
        var type = line.dropFirst("extension ".count)
        for end in [": ", " {"] {
            if let found = type.firstRange(of: end) { type = type[..<found.lowerBound] }
        }
        return type.last == ":" ? type.dropLast() : type
    }

    static func imported(_ module: String) -> String {
        let name = String(module.map { $0.isLetter || $0.isNumber ? $0 : "_" })
        return name.first?.isNumber == true ? "_" + name.dropFirst() : name
    }
}

extension OpenAPI.Generator.Output {

    fileprivate struct Call {
        let name: String
        let count: Int
        let body: String
        let setup: [String]
        let imports: [String]

        init(name: String, count: Int, body: String? = nil, setup: [String] = [], imports: [String] = []) {
            self.name = name
            self.count = count
            self.body = body ?? "Benchmark.consume(\(name))"
            self.setup = setup
            self.imports = imports
        }
    }
}

extension OpenAPI.Generator.Output.Call {

    fileprivate var text: String {
        let block = body.hasPrefix("\n") ? "{\(body)}" : "{ \(body) }"
        let record = "Self.record(\"\(name)\", expected: \(count)) \(block)"
        guard !setup.isEmpty else { return "        \(record)\n" }
        return "        do {\n" + (setup + [record]).map { "            \($0)\n" }.joined() + "        }\n"
    }
}
