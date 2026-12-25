extension OpenAPI.Generator {

    struct Markup {

        private(set) var name: String?

        private(set) var prefix: String?

        private(set) var namespace: String?

        private(set) var isAttribute = false

        private(set) var isWrapped = false

        private(set) var within: String?

        private(set) var entries: (name: String?, key: String, value: String)?
    }
}

extension OpenAPI.Generator.Markup {

    init(_ objects: [IETF.RFC.`8259`.Object]) {
        let stated = { (key: String) in objects.lazy.compactMap { $0[key] }.first }
        name = stated("name")?.string
        prefix = stated("prefix")?.string
        namespace = stated("namespace")?.string
        isAttribute = stated("attribute")?.bool == true
        isWrapped = stated("wrapped")?.bool == true
        within = stated("x-within")?.string
        if let entries = stated("x-entries")?.object {
            self.entries = (entries["name"]?.string, entries["key"]?.string ?? "key", entries["value"]?.string ?? "value")
        }
    }

    func tag(_ name: String) -> String { Self.tag(name, prefix: prefix, namespace: within == nil ? namespace : nil) }

    var outer: String? { within.map { Self.tag($0, prefix: nil, namespace: namespace) } }

    private static func tag(_ name: String, prefix: String?, namespace: String?) -> String {
        let literal = OpenAPI.Generator.Name.literal
        guard prefix != nil || namespace != nil else { return literal(name) }
        let parts = [literal(name)] + [prefix.map { "prefix: \(literal($0))" }, namespace.map { "namespace: \(literal($0))" }].compactMap { $0 }
        return "XML.Tag(\(parts.joined(separator: ", ")))"
    }
}
