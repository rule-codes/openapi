extension OpenAPI.Generator {

    /// What a key of `paths` names: a path and, where a vendor writes one into the key, the
    /// query that every request of its operations carries.
    struct Address {

        var path: String

        var query: [(name: String, value: String)]

        init(_ text: String) {
            guard let mark = text.firstIndex(of: "?") else {
                path = text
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

    /// The query as a key writes it, with its `?`; empty where there is none.
    static func suffix(_ query: [(name: String, value: String)]) -> String {
        guard !query.isEmpty else { return "" }
        return "?" + query.map { $0.value.isEmpty ? $0.name : "\($0.name)=\($0.value)" }.joined(separator: "&")
    }

    /// What tells the operations of this query from those without it, in a Swift name.
    static func word(_ query: [(name: String, value: String)]) -> String {
        query.map { OpenAPI.Generator.Name($0.name).type + ($0.value == "true" ? "" : OpenAPI.Generator.Name($0.value).type) }.joined()
    }
}
