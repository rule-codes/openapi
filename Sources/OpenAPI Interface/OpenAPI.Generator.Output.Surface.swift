extension OpenAPI.Generator.Output {

    struct Surface {

        private let text: String
    }
}

extension OpenAPI.Generator.Output.Surface {

    init(_ declarations: some Swift::Sequence<String>) {
        text = declarations.flatMap { $0.split(separator: "\n") }.compactMap(Self.stated).joined(separator: "\n")
    }

    private static let openings = ["public var ", "public let ", "public init(", "public func ", "public typealias ", "func ", "case ", "indirect case "]

    private static func stated(_ line: Substring) -> Substring? {
        let line = line.drop(while: \.isWhitespace)
        guard openings.contains(where: line.hasPrefix), !line.hasPrefix("case ."), !line.hasPrefix("case \"") else { return nil }
        let isCase = line.hasPrefix("case ") || line.hasPrefix("indirect case ")
        return line.split(separator: isCase ? " = \"" : " {", maxSplits: 1, omittingEmptySubsequences: false).first
    }

    private static let kinds: [(type: String, modules: [String])] = [
        ("[Byte]", ["Byte"]),
        ("HTTP.Body.Media", ["HTTP", "HTTP_Router", "IETF_RFC_9110"]),
        ("HTTP.Body.Multipart.File", ["HTTP", "HTTP_Router_Multipart", "IETF_RFC_9110"]),
        ("HTTP.Body.Multipart.Related<", ["Byte", "HTTP", "HTTP_Router_Multipart", "IETF_RFC_9110"]),
        ("HTTP.Reply.Message<", ["HTTP", "HTTP_Router_Reply", "IETF_RFC_9110"]),
        ("GraphQL.", ["GraphQL_Interface"]),
        ("JSON.Text<", ["Form_JSON"]),
        ("HTTP.Stream<", ["HTTP", "HTTP_Router_Interface"]),
        ("W3C.SOAP.Fault<", ["W3C_SOAP"]),
    ]

    func modules(importing imported: Set<String>, formats: [OpenAPI.Generator.Format]) -> Set<String> {
        var passed: Set<String> = []
        for kind in Self.kinds where text.contains(kind.type) { passed.formUnion(imported.intersection(kind.modules)) }
        for name in ["JSON", "XML"] where holds(name) { passed.insert(name) }
        for format in formats where text.contains(format.type) {
            if let modules = format.modules, modules.passing == .passed { passed.insert(modules.type) }
            guard !format.isBytes else { continue }
            if !format.isOwn { passed.insert("Coder") }
            if imported.contains(format.modules?.json ?? "JSON") {
                passed.formUnion(["JSON", format.modules?.json ?? "JSON"])
            } else if imported.contains(format.modules?.form ?? "Form") || format.modules == nil && imported.contains("HTTP_Router_Form") {
                passed.formUnion(["Form", format.modules?.form ?? "Form"])
            }
        }
        return passed
    }

    private func holds(_ type: String) -> Bool {
        OpenAPI.Generator.Mention.all(of: type, in: text).contains { mention in
            mention.before.map { $0.isLetter || $0.isNumber || "._".contains($0) } != true
                && mention.after.first.map { $0.isLetter || $0.isNumber || "._:".contains($0) } != true
        }
    }
}
