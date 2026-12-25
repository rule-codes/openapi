extension OpenAPI.Generator {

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

    static func suffix(_ query: [(name: String, value: String)]) -> String {
        guard !query.isEmpty else { return "" }
        return "?" + query.map { $0.value.isEmpty ? $0.name : "\($0.name)=\($0.value)" }.joined(separator: "&")
    }

    static func word(_ query: [(name: String, value: String)]) -> String {
        query.map { OpenAPI.Generator.Name($0.name).type + ($0.value == "true" ? "" : OpenAPI.Generator.Name($0.value).type) }.joined()
    }
}
