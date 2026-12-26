extension OpenAPI.Generator {

    struct Offers {

        private(set) var files: OpenAPI.Map<String> = [:]

        private(set) var left: OpenAPI.Map<String> = [:]

        private var offering: Set<String> = []

        private var offers: [(name: String, offers: [Offer], replies: [String])] = []
    }
}

extension OpenAPI.Generator.Offers {

    typealias Offer = OpenAPI.Generator.Offer
    typealias Name = OpenAPI.Generator.Name

    mutating func add(_ offers: [Offer], replies: [String], of name: String, _ full: String, children: [String]) -> String {
        for offer in offers { if let reason = offer.reason { left[offer.operation] = reason.rawValue } }
        let offered = offers.filter(\.isOffered)
        let above = children.filter { offering.contains("\(name).\(Name($0).type)") }
        if !offered.isEmpty || !above.isEmpty { offering.insert(name) }
        if !offered.isEmpty { self.offers.append((name, offered, replies)) }
        guard offered.count < offers.count || above.count < children.count else { return "" }
        let empty = "Interface::Interface.Empty<\(full)>"
        let cons = { (head: String, tail: String) in "Interface::Interface.Cons<\(head), \(tail)>" }
        let operations = offered.reversed().reduce(empty) { cons($1.type, $0) }
        let members = above.reversed().reduce(empty) { cons("\(full).Structure.\(Name.escaped(Name($1).property))", $0) }
        return """

            extension \(full).Structure {
                public typealias Offered = Interface::Interface.Offer<\(operations), \(members)>
            }

            """
    }

    mutating func write(types: [String], renamed: (String) -> String) {
        let circles = OpenAPI.Generator.Circles(types)
        for (name, offers, replies) in offers {
            let taken = Set(offers.flatMap(\.members).map(\.type))
            let unshaped = taken.filter(circles.reaches)
            files[name] = renamed((offers.map { $0.text(unshaped: unshaped) } + replies).joined(separator: "\n"))
        }
    }
}

extension OpenAPI.Generator.Offers {

    static func reply(_ type: String, _ cases: [(status: OpenAPI.Generator.Route.Status, body: OpenAPI.Generator.Answer.Coded?)]) -> String {
        var read = ""
        var write = ""
        for (status, body) in cases {
            let name = Name.literal(status.name)
            let coder = body.map { OpenAPI.Generator.Encoding.json.coder($0.output) }
            read += "                case \(name): .\(status.name)\(coder.map { "(try \($0).parse(json: json))" } ?? "")\n"
            write += "                case .\(status.name)\(coder == nil ? "" : "(let value)"): (\(name), \(coder.map { "try \($0).json(value)" } ?? ".null"))\n"
        }
        return """
            extension \(type): JSON.Coded {
                public static var coder: HTTP.Reply.Named<Self> {
                    .init(
                        reading: { (name: String, json: JSON) throws(JSON.Error) in
                            switch name {
            \(read)                default: nil
                            }
                        },
                        writing: { (value: Self) throws(JSON.Error) in
                            switch value {
            \(write)                }
                        }
                    )
                }
            }

            """
    }

    static func headers(_ type: String) -> String {
        """
        extension \(type): JSON.Coded {
            public static var coder: HTTP.Header.Arguments<Self> { .init() }
        }

        """
    }

    static func imports(for text: String, formats: [OpenAPI.Generator.Format]) -> [String: Bool] {
        var imports = ["JSON": true]
        if text.contains("Map.Coder(") { imports["Coder"] = false }
        if text.contains("Form.JSON(") {
            imports["Form"] = false
            imports["Form_JSON"] = false
        }
        if text.contains("Unshaped(") || text.contains("HTTP.") { imports["HTTP_Router_Arguments"] = false }
        if text.contains("HTTP.Header.Arguments<") || text.contains("HTTP.Reply.Named<") {
            for module in ["HTTP", "HTTP_Router_Arguments"] { imports[module] = true }
        } else if text.contains("HTTP.") {
            imports["HTTP"] = false
        }
        for format in formats where text.contains(format.type) {
            guard let modules = format.modules else { continue }
            imports[modules.type] = false
            imports[modules.json] = false
        }
        return imports
    }
}
