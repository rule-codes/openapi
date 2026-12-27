extension OpenAPI.Generator {

    struct Address {

        var template: Template

        var query: [(name: String, value: String)]

        var header: (name: String, value: String)?

        var mark: String?

        init(_ text: String) {
            var text = text[...]
            if let mark = text.firstIndex(of: "#"), let equals = text[mark...].firstIndex(of: "=") {
                header = (String(text[text.index(after: mark)..<equals]), String(text[text.index(after: equals)...]))
                text = text[..<mark]
            }
            if let start = text.firstIndex(of: "#") {
                mark = String(text[text.index(after: start)...])
                text = text[..<start]
            }
            guard let mark = text.firstIndex(of: "?") else {
                template = Template(description: String(text))
                query = []
                return
            }
            template = Template(description: String(text[..<mark]))
            query = text[text.index(after: mark)...].split(separator: "&").map { pair in
                guard let equals = pair.firstIndex(of: "=") else { return (String(pair), "") }
                return (String(pair[..<equals]), String(pair[pair.index(after: equals)...]))
            }
        }
    }
}

extension OpenAPI.Generator.Address {

    static func suffix(_ query: [(name: String, value: String)]) -> String {
        guard !query.isEmpty else { return "" }
        return "?" + query.map { $0.value.isEmpty ? $0.name : "\($0.name)=\($0.value)" }.joined(separator: "&")
    }

    var suffix: String { Self.suffix(query) + (header.map(Self.fragment) ?? mark.map { "#\($0)" } ?? "") }

    var isMarked: Bool { header != nil || mark != nil }

    static func fragment(_ header: (name: String, value: String)) -> String { "#\(header.name)=\(header.value)" }

    func tells(_ identifier: String) -> Bool { query.contains { $0.value == identifier } }

    func parts(marking marks: [(name: String, value: String)]) -> [String] {
        let literal = OpenAPI.Generator.Name.literal
        let marked = Set(marks.map(\.name))
        let fields = query.filter { !marked.contains($0.name) }.map { "HTTP.Query.Pair(\(literal($0.name)), \(literal($0.value)))" }
        guard let header else { return fields }
        return fields + [
            "HTTP.Header.Exact<HTTP.Router.Request>(.init(unchecked: \(literal(header.name))), .init(unchecked: \(literal(header.value))))"
        ]
    }

    func fixes(_ parameter: OpenAPI.Parameter) -> Bool {
        switch parameter.place {
        case .header: parameter.name.lowercased() == header?.name.lowercased()
        case .query: query.contains { $0.name == parameter.name }
        default: false
        }
    }

    static func word(_ query: [(name: String, value: String)]) -> String {
        query.map { OpenAPI.Generator.Name($0.name).type + (["", "true"].contains($0.value) ? "" : OpenAPI.Generator.Name($0.value).type) }.joined()
    }
}
