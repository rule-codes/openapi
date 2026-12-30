internal import W3C_XML

extension OpenAPI.Generator {

    struct Markup {

        private(set) var name: String?

        private(set) var prefix: String?

        private(set) var namespace: String?

        private(set) var isAttribute = false

        private(set) var isWrapped = false

        private(set) var isText = false

        private(set) var isBeside = false

        private(set) var soap: (edition: OpenAPI.Generator.Soap, part: OpenAPI.Generator.Soap.Part)?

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
        isText = stated("nodeType")?.string == "text"
        isBeside = stated("x-beside")?.bool == true
        within = stated("x-within")?.string
        if let value = stated("x-soap"), let edition = OpenAPI.Generator.Soap(value) {
            soap = value.object?["part"]?.string.flatMap(OpenAPI.Generator.Soap.Part.init(rawValue:)).map { (edition, $0) }
        }
        if let entries = stated("x-entries")?.object {
            self.entries = (entries["name"]?.string, entries["key"]?.string ?? "key", entries["value"]?.string ?? "value")
        }
    }

    func tag(_ name: String) throws(OpenAPI.Error) -> String {
        switch soap {
        case (let edition, .envelope)?: edition.envelope
        case (let edition, .content)?: edition.body
        case (_, .header)?, (_, .body)?, nil: try stated(name)
        }
    }

    var surrounding: String? {
        switch soap {
        case (let edition, .header)?: edition.header
        case (let edition, .body)?: edition.body
        case (_, .envelope)?, (_, .content)?, nil: nil
        }
    }

    private func stated(_ name: String) throws(OpenAPI.Error) -> String {
        try Self.tag(name, prefix: prefix, namespace: within == nil ? namespace : nil)
    }

    var outer: String? {
        get throws(OpenAPI.Error) {
            guard let within else { return nil }
            return try Self.tag(within, prefix: nil, namespace: namespace)
        }
    }

    static func named(_ name: String) throws(OpenAPI.Error) -> String {
        try check(name)
        return OpenAPI.Generator.Name.literal(name)
    }

    static func check(_ name: String) throws(OpenAPI.Error) {
        do throws(W3C.XML.Name.Error) {
            _ = try W3C.XML.Name(name)
        } catch {
            throw .unexpected(.string(name), at: JSON_Schema.Location(["xml", "name"]))
        }
    }

    private static func tag(_ name: String, prefix: String?, namespace: String?) throws(OpenAPI.Error) -> String {
        try check(prefix.map { "\($0):\(name)" } ?? name)
        let literal = OpenAPI.Generator.Name.literal
        guard prefix != nil || namespace != nil else { return literal(name) }
        let parts = [literal(name)] + [prefix.map { "prefix: \(literal($0))" }, namespace.map { "namespace: \(literal($0))" }].compactMap { $0 }
        return "XML.Tag(\(parts.joined(separator: ", ")))"
    }
}
