extension OpenAPI.Generator {

    struct Address {

        var template: Template

        var query: [(name: String, value: String)]

        var header: (name: String, value: String)?

        var mark: String?

        init(_ text: String) {
            let marked = OpenAPI.Generator.Halves(text, at: "#")
            if let marked, let field = OpenAPI.Generator.Halves(marked.after, at: "=") {
                header = (String(field.before), String(field.after))
            } else {
                mark = marked.map { String($0.after) }
            }
            let address = marked?.before ?? text[...]
            let asked = OpenAPI.Generator.Halves(address, at: "?")
            template = Template(description: String(asked?.before ?? address))
            query = (asked?.after ?? "").split(separator: "&").map { pair in
                guard let field = OpenAPI.Generator.Halves(pair, at: "=") else { return (String(pair), "") }
                return (String(field.before), String(field.after))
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
