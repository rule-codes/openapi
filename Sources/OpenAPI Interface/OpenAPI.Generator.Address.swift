extension OpenAPI.Generator {

    struct Address {

        var path: String

        var query: [(name: String, value: String)]

        var header: (name: String, value: String)?

        init(_ text: String) {
            var text = text[...]
            if let mark = text.firstIndex(of: "#"), let equals = text[mark...].firstIndex(of: "=") {
                header = (String(text[text.index(after: mark)..<equals]), String(text[text.index(after: equals)...]))
                text = text[..<mark]
            }
            guard let mark = text.firstIndex(of: "?") else {
                path = String(text)
                query = []
                return
            }
            path = String(text[..<mark])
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

    var suffix: String { Self.suffix(query) + (header.map(Self.fragment) ?? "") }

    static func fragment(_ header: (name: String, value: String)) -> String { "#\(header.name)=\(header.value)" }

    var parts: [String] {
        let literal = OpenAPI.Generator.Name.literal
        let fields = query.map { "HTTP.Query.Pair(\(literal($0.name)), \(literal($0.value)))" }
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
        query.map { OpenAPI.Generator.Name($0.name).type + ($0.value == "true" ? "" : OpenAPI.Generator.Name($0.value).type) }.joined()
    }
}
