extension OpenAPI.Generator {

    struct Support {

        let profile: Profile

        let origins: [String]

        let servers: [OpenAPI.Server]

        private let names: [String: String]

        init(_ profile: Profile, origins: [String], servers: [OpenAPI.Server], beside types: Set<String>) {
            self.profile = profile
            self.origins = origins
            self.servers = servers
            var taken = types.union(Part.allCases.compactMap(\.type))
            var names: [String: String] = [:]
            for type in Part.allCases.compactMap(\.type) where types.contains(type) {
                let name = OpenAPI.Generator.Name.Free(taken: taken)(type + "Value")
                taken.insert(name)
                names[type] = name
            }
            self.names = names
        }
    }
}

extension OpenAPI.Generator.Support {

    func renamed(_ text: String) -> String {
        names.reduce(text) { text, name in text.replacing("\(profile.namespace).\(name.key)<", with: "\(profile.namespace).\(name.value)<") }
    }

    private func renamed(part text: String) -> String {
        names.reduce(text) { text, name in
            [("struct ", "<"), ("enum ", "<"), (".", "<"), (".", "."), (".", " "), (".", ":")].reduce(text) { text, ends in
                text.replacing("\(ends.0)\(name.key)\(ends.1)", with: "\(ends.0)\(name.value)\(ends.1)")
            }
        }
    }

    static func file(_ text: String, codes: Bool = false, formats: [OpenAPI.Generator.Format]) -> String {
        let imports = imports(for: text, codes: codes, formats: formats)
        return imports.isEmpty ? text : imports + "\n" + text
    }

    private static func without(_ module: String, in text: String) -> String {
        var written = ""
        for piece in text.split(separator: module, omittingEmptySubsequences: false) {
            let isWhole = piece.first.map { $0.isLetter || $0.isNumber || $0 == "_" } != true
            let isDeclared = written.hasSuffix("struct ") || written.hasSuffix("enum ")
            let isMember = written.last == "." && !["HTTP.Reply.", "HTTP.Body.", "HTTP.Header."].contains(where: written.hasSuffix)
            if piece.startIndex > text.startIndex, !isWhole || !isDeclared && !isMember { written += module }
            written += piece
        }
        return written
    }

    private static func imports(for source: String, codes: Bool, formats: [OpenAPI.Generator.Format]) -> String {
        let text = ["Form", "HTTP", "JSON", "XML"].reduce(source) { without($1, in: $0) }
        let has = { (part: String) in text.contains(part) }
        let isContract = has("@Interface(")
        let hasMultipart = has("HTTP.Body.multipart(") || has("HTTP.Body.related(") || has("HTTP.Body.Multipart.")
        let readsReply = text.ranges(of: "HTTP.Operation {").count > text.ranges(of: "public static var reply:").count
        let writesReply = has("HTTP.Reply.JSON<")
        let isJSON = has("HTTP.Body.json(") || has("HTTP.Body.JSON(") || readsReply || has("HTTP.Reply.JSON")
        let hasHeaders = has("HTTP.Header.Record")
        let hasMedia = has("HTTP.Body.Media")
        let declares = { (module: String, text: String) in
            ["HTTP.Reply.\(module)", "HTTP.Body.\(module)", "HTTP.Header.\(module)", "\"\(module)\""].reduce(text) { $0.replacing($1, with: "") }
                .split { !($0.isLetter || $0.isNumber || $0 == "_") }.contains(Substring(module))
        }
        let namesJSON = declares("JSON", text)
        let namesXML = ["XML.Coder", "HTTP.Body.XML(", "HTTP.Reply.XML<", "XML.Member("].contains(where: has) || declares("XML", text)
        let offersXML = has("XML.Coded") || declares("XML", text.replacing("XML.", with: ""))
        let namesForm =
            names(text, "Form") || ["String", "Int64", "Int32", "UInt", "UInt32", "UInt64", "Double", "Bool"].contains { has("Joined<\($0)>") || has("JoinedValue<\($0)>") }
            || has("Joined<Coder::Coder.Text<") || has("JoinedValue<Coder::Coder.Text<")
        let imports: [(module: String, isPublic: Bool, isUsed: Bool)] = [
            ("Byte", true, has("[Byte]")),
            ("Coder", true, has("Coder::Coder.Text<")),
            ("Coder_Macros", false, has("@Named(") || has("@Absent(")),
            (OpenAPI.Generator.Queries.runtime, true, has("GraphQL.")),
            ("Form", namesForm, namesForm || has(", in: .dotted")),
            ("Form_JSON", true, has("JSON.Text<")),
            ("Form_Macros", true, has("@Form(")),
            ("Form_XML", false, has("XML.Coder(form: ")),
            ("HTTP", true, has("HTTP.")),
            (
                "HTTP_Router", hasMultipart || hasHeaders || hasMedia,
                hasMultipart || hasHeaders || hasMedia || has("HTTP.Body.Coded(") || has("HTTP.Segment(") || has("HTTP.Segment.Value<")
                    || has("HTTP.Segments.Reserved<") || has("HTTP.Segments.Address<") || has("HTTP.Segments.Except(")
                    || has("HTTP.Target.Origin(") || has("HTTP.Target.Prefix(") || has("HTTP.Target.Host(") || has("HTTP.Target.Address(") || has("HTTP.Query.Pair(")
                    || has("HTTP.Header.Exact<") || has("HTTP.Reply.Cases<") || has("GraphQL.Reply<")
            ),
            ("HTTP_Router_Form", hasHeaders, hasHeaders || has("HTTP.Body.form(") || has("HTTP.Query.form(") || has("HTTP.Segment.form(")),
            ("HTTP_Router_Interface", true, isContract),
            ("HTTP_Router_JSON", readsReply || writesReply, isJSON),
            ("HTTP_Router_Multipart", true, hasMultipart),
            ("HTTP_Router_Reply", true, has("HTTP.Reply.")),
            ("IETF_RFC_3986", true, has("IETF.RFC.`3986`")),
            ("IETF_RFC_9110", has("HTTP.Header.Form<"), has("@HTTP.Route<") || has("HTTP.Header.Exact<")),
            ("IETF_RFC_10008", false, has("@HTTP.Route<") && has("\n        .query\n")),
            ("HTTP_Router_Stream", true, has("HTTP.Stream<")),
            ("HTTP_Router_XML", has("HTTP.Reply.XML<"), has("HTTP.Body.XML(") || has("HTTP.Reply.XML<")),
            ("XML", offersXML, namesXML),
            ("W3C_SOAP", has("W3C.SOAP.Fault<"), has("W3C.SOAP.")),
            ("Interface", true, isContract),
            ("JSON", codes || namesJSON, isJSON || namesJSON || has(", end: .part(")),
            ("JSON_Macros", true, has("@Coded(")),
        ]
        let isRead = isJSON || has("GraphQL.") || has("@Coded(") || has(".coder")
        let isForm = has("@Form(") || has("XML.Coder(form: ") || has("HTTP.Segment.form(") || has(".fields") || has("Joined<") || has("JoinedValue<")
        var stated: [String: Bool] = [:]
        for format in formats where has(format.type) {
            guard let modules = format.modules else { continue }
            stated[modules.type] = true
            if isRead, modules.json != modules.type { stated[modules.json] = false }
            if isForm { stated[modules.form] = stated[modules.form] == true || has("Joined<\(format.type)>") || has("JoinedValue<\(format.type)>") }
        }
        let all = imports.filter(\.isUsed).map { (module: $0.module, isPublic: $0.isPublic) } + stated.sorted { $0.key < $1.key }.map { (module: $0.key, isPublic: $0.value) }
        return all.reduce(into: "") { lines, line in
            lines += "\(line.isPublic ? "public " : "")import \(line.module)\n"
        }
    }

    private static func names(_ text: String, _ module: String) -> Bool {
        text.ranges(of: "\(module).").contains { range in
            guard range.lowerBound > text.startIndex else { return true }
            let before = text[text.index(before: range.lowerBound)]
            return !(before.isLetter || before.isNumber || before == "_")
        }
    }

    private var named: String {
        guard !origins.isEmpty else { return "" }
        let list = origins.map(OpenAPI.Generator.Name.literal).joined(separator: ", ")
        return "extension \(profile.namespace) {\n    public static let origins: [String] = [\(list)]\n}\n"
    }

    private var addressed: String {
        let functions = servers.compactMap { server in
            server.extensions["x-name"]?.string.map { Self.address(of: server, named: $0) }
        }
        guard !functions.isEmpty else { return "" }
        return "extension \(profile.namespace) {\n\(functions.joined(separator: "\n"))}\n"
    }

    private static func address(of server: OpenAPI.Server, named name: String) -> String {
        var values: [(placeholder: String, local: String)] = []
        var parameters: [String] = []
        for (key, variable) in server.variables ?? [:] {
            let label = OpenAPI.Generator.Name(key).property
            values.append(("{\(key)}", OpenAPI.Generator.Name.local(OpenAPI.Generator.Name.escaped(label))))
            let given = variable.default.isEmpty ? "" : " = \(OpenAPI.Generator.Name.literal(variable.default))"
            parameters.append("\(OpenAPI.Generator.Name.parameter(OpenAPI.Generator.Name.escaped(label))): String\(given)")
        }
        let function = OpenAPI.Generator.Name.escaped(OpenAPI.Generator.Name(name).property)
        let body = assembled(server.template, values).map { "        \($0)\n" }.joined()
        return "    public static func \(function)(\(parameters.joined(separator: ", "))) -> String {\n\(body)    }\n"
    }

    private static func assembled(_ template: String, _ values: [(placeholder: String, local: String)]) -> [String] {
        var rest = template[...]
        var appended: [String] = []
        var lengths: [String] = []
        var fixed = 0
        while !rest.isEmpty {
            let next = values.lazy.compactMap { value in rest.ranges(of: value.placeholder).first.map { ($0, value.local) } }
                .min { $0.0.lowerBound < $1.0.lowerBound }
            let text = String(rest[..<(next?.0.lowerBound ?? rest.endIndex)])
            if !text.isEmpty {
                appended.append(OpenAPI.Generator.Name.literal(text))
                fixed += text.utf8.count
            }
            guard let (range, local) = next else { break }
            appended.append(local)
            lengths.append("\(local).utf8.count")
            rest = rest[range.upperBound...]
        }
        guard !lengths.isEmpty else { return [OpenAPI.Generator.Name.literal(template)] }
        return ["var address = \"\"", "address.reserveCapacity(\(([String(fixed)] + lengths).joined(separator: " + ")))"]
            + appended.map { "address += \($0)" }
            + ["return address"]
    }

    var joined: String {
        let type = Part.joined.type ?? ""
        return names[type] ?? type
    }

    func text(for sources: [String], types: [String]) -> (types: String, apart: String?) {
        let space = profile.namespace
        let uses = { (texts: [String], name: String) in texts.contains { $0.contains("\(space).\(name)") } }
        var parts: [(part: Part, text: String)] = []
        var written = sources
        for part in Part.allCases where uses(written, part.type.map { "\(names[$0] ?? $0)<" } ?? part.function) {
            let text = renamed(part: part.text(space))
            parts.insert((part, text), at: 0)
            written.append(text)
        }
        let others = types + parts.filter { $0.part != .joined }.map(\.text)
        let isApart = !uses(others, "\(joined)<")
        let apart = isApart ? parts.first { $0.part == .joined }.map { Self.importing($0.text) } : nil
        let held = parts.filter { !isApart || $0.part != .joined }.map(\.text)
        return (Self.importing(([named, addressed].filter { !$0.isEmpty } + held).joined(separator: "\n")), apart)
    }

    private static func importing(_ text: String) -> String {
        let modules = ["Coder", "Form", "JSON", "XML"].filter { text.contains("\($0).") }
        guard !modules.isEmpty else { return text }
        return modules.map { "public import \($0)\n" }.joined() + "\n" + text
    }
}
