extension OpenAPI.Generator.Coverage {

    struct Route {

        private var method: OpenAPI.Method?

        private var path = ""

        private var query: [(name: String, value: String)] = []

        private var header: (name: String, value: String)?

        private(set) var isRead = true

        private var isStream = false

        private var operation = ""

        private var isAddressed = false

        private var fields: [String] = []

        private var records: [String] = []

        private var replies: [String] = []
    }
}

extension OpenAPI.Generator.Coverage.Route {

    static let opening = "HTTP.Route<"

    private static let answering = "HTTP.Header.reply("

    private static let pathless = [
        "HTTP.Query", "HTTP.Body", "HTTP.Header", "HTTP.Cookie", "HTTP.Content", "HTTP.Segment.End(", "HTTP.Bearer",
        "HTTP.Target.Host(", "HTTP.Target.Origin(", "HTTP.Target.Prefix(", "HTTP.Segments.Except(", ".minimum(",
    ]

    static func routes(in source: String) -> [Self] {
        var routes: [Self] = []
        var isStream = false
        var operation = ""
        var lines = source.substituting("HTTP::HTTP.", with: "HTTP.").split(separator: "\n").makeIterator()
        while let line = lines.next() {
            if let halves = OpenAPI.Generator.Halves(line, at: answering), var last = routes.popLast() {
                last.replies += halves.after.split(separator: ".self").prefix(1).map(String.init)
                routes.append(last)
            }
            if let halves = OpenAPI.Generator.Halves(line, at: "extension ") {
                isStream = line.hasSuffix(": HTTP.Streaming {") || line.hasSuffix(": HTTP.Headed {")
                operation = String(halves.after.prefix { $0 != ":" })
            }
            guard line.contains(opening), line.hasSuffix("{") else { continue }
            var route = Self()
            route.isStream = isStream
            route.operation = operation
            while var part = lines.next()?.drop(while: \.isWhitespace), part != "}" {
                while isOpen(part), let rest = lines.next() { part += rest.drop(while: \.isWhitespace) }
                route.read(part)
            }
            if route.method != nil { routes.append(route) }
        }
        return routes
    }

    private static func isOpen(_ text: Substring) -> Bool {
        let code = text.split(separator: "\"", omittingEmptySubsequences: false).enumerated().filter { $0.offset.isMultiple(of: 2) }.map(\.element).joined()
        return code.count { $0 == "(" || $0 == "{" } > code.count { $0 == ")" || $0 == "}" }
    }

    static func pattern(of text: String) -> String {
        var pattern = ""
        var isInside = false
        for character in text {
            if character == "}" { isInside = false }
            if !isInside { pattern.append(character) }
            if character == "{" { isInside = true }
        }
        return pattern
    }

    var pattern: String { isAddressed ? Self.pattern(ofOperation: operation) : Self.pattern(of: description) }

    func pattern(marked: Set<String>) -> String {
        let named = Self.pattern(ofOperation: operation)
        return !isAddressed && marked.contains(named) ? named + " " + Self.pattern(of: description) : pattern
    }

    static func pattern(ofOperation operation: String) -> String {
        if let halves = OpenAPI.Generator.Halves(operation, at: ".API.") { return "@" + halves.after }
        return "@" + operation.drop { $0 != "." }.dropFirst()
    }

    func headers(declared records: [String: [String]]) -> [String] { fields + self.records.flatMap { records[$0] ?? [] } }

    func replies(declared records: [String: [String]]) -> [String] { replies.flatMap { records[$0] ?? [] } }

    static func records(in source: String) -> [String: [String]] {
        var records: [String: [String]] = [:]
        var holder = ""
        var ending: String?
        for line in source.split(separator: "\n") {
            if line.hasPrefix("extension ") {
                holder = String(line.dropFirst("extension ".count).prefix { $0 != " " && $0 != ":" })
                ending = nil
                continue
            }
            let part = line.drop(while: \.isWhitespace)
            if part.hasPrefix("public static var names:") {
                ending = ""
            } else if part.hasPrefix("public static var prefixes:") {
                ending = "*"
            } else if part.hasPrefix("public static var ") || part.hasPrefix("public init(") {
                ending = nil
            }
            if let ending { records[holder, default: []] += strings(in: part).map { $0 + ending } }
        }
        return records
    }

    private static func strings(in text: Substring) -> [String] {
        text.split(separator: "\"", omittingEmptySubsequences: false).enumerated()
            .filter { !$0.offset.isMultiple(of: 2) }
            .map { String($0.element) }
    }

    private mutating func read(_ part: Substring) {
        if part.contains("W3C.SOAP.Edition.") { isAddressed = true }
        if part == "HTTP.Target.Address()" {
            isAddressed = true
            return
        }
        if part.hasPrefix("HTTP.Header.record("), let type = part.dropFirst("HTTP.Header.record(".count).split(separator: ".self").first {
            records.append(String(type))
        } else if part.hasPrefix("HTTP.Header.Fields"), let prefix = Self.strings(in: part).first {
            fields.append(prefix + "*")
        } else if part.hasPrefix("HTTP.Header."), !part.hasPrefix("HTTP.Header.Exact<"), let name = Self.strings(in: part).first {
            fields.append(name)
        }
        if part.hasPrefix("HTTP.Header.Exact<") {
            let texts = Self.strings(in: part)
            if texts.count == 2, texts[0] != "x-amz-signing-name" { header = (texts[0], texts[1]) }
        } else if part.hasPrefix("HTTP.Body.form("), let halves = OpenAPI.Generator.Halves(part, at: "marks: [") {
            var texts = ArraySlice(Self.strings(in: halves.after))
            while let name = texts.popFirst(), let value = texts.popFirst() { query.append((name, value)) }
        } else if part.hasPrefix("HTTP.Query.Pair(") {
            let texts = Self.strings(in: part)
            if texts.count == 2 { query.append((texts[0], texts[1])) }
        } else if part.hasPrefix("."), let method = OpenAPI.Method(rawValue: String(part.dropFirst())) {
            self.method = method
        } else if part.hasPrefix("\""), part.hasSuffix("\""), !part.contains("\\") {
            path += "/" + part.dropFirst().dropLast()
        } else if part.hasPrefix("\\.") {
            path += "/{\(part.dropFirst(2))}"
        } else if part.hasPrefix("HTTP.Segment(\""), let text = Self.quoted(part, after: "HTTP.Segment(\"") {
            path += "/" + text
        } else if part.hasPrefix("HTTP.Segment.form(") || part.hasPrefix("HTTP.Segments.Address<") {
            path += "/{}"
        } else if part.hasPrefix("HTTP.Segment.Value<") || part.hasPrefix("HTTP.Segments.Reserved<") {
            if let literal = Self.quoted(part, after: "after: \"") { path += "/" + literal }
            path += "/{}" + (Self.quoted(part, after: "ending: \"") ?? "")
        } else if !Self.pathless.contains(where: part.hasPrefix) {
            isRead = false
            path += "/\(part)"
        }
    }

    private static func quoted(_ part: Substring, after opening: String) -> Substring? {
        OpenAPI.Generator.Halves(part, at: opening).flatMap { OpenAPI.Generator.Halves($0.after, at: "\"")?.before }
    }
}

extension OpenAPI.Generator.Coverage.Route: CustomStringConvertible {

    var description: String {
        [method?.rawValue.uppercased(), path.isEmpty ? "/" : path].compactMap(\.self).joined(separator: " ") + OpenAPI.Generator.Address.suffix(query)
            + (header.map(OpenAPI.Generator.Address.fragment) ?? "") + (isStream ? OpenAPI.Generator.Route.Stream.ending : "")
    }
}
