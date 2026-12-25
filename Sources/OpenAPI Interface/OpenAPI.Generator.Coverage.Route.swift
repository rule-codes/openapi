extension OpenAPI.Generator.Coverage {

    struct Route {

        private var method: OpenAPI.Method?

        private var path = ""

        private(set) var isRead = true
    }
}

extension OpenAPI.Generator.Coverage.Route {

    static let opening = "HTTP.Route<"

    private static let pathless = [
        "HTTP.Query", "HTTP.Body", "HTTP.Header", "HTTP.Cookie", "HTTP.Content", "HTTP.Segment.End(", "HTTP.Bearer",
        "HTTP.Target.Origin(",
    ]

    static func routes(in source: String) -> [Self] {
        var routes: [Self] = []
        var lines = source.split(separator: "\n").makeIterator()
        while let line = lines.next() {
            guard line.contains(opening), line.hasSuffix("{") else { continue }
            var route = Self()
            while let part = lines.next()?.drop(while: \.isWhitespace), part != "}" { route.read(part) }
            if route.method != nil { routes.append(route) }
        }
        return routes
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

    var pattern: String { Self.pattern(of: description) }

    private mutating func read(_ part: Substring) {
        if part.hasPrefix("."), let method = OpenAPI.Method(rawValue: String(part.dropFirst())) {
            self.method = method
        } else if part.hasPrefix("\""), part.hasSuffix("\""), !part.contains("\\") {
            path += "/" + part.dropFirst().dropLast()
        } else if part.hasPrefix("\\.") {
            path += "/{\(part.dropFirst(2))}"
        } else if let text = Self.argument(of: part, after: "HTTP.Segment(\"") {
            path += "/" + text
        } else if part.hasPrefix("HTTP.Segment.Value<") {
            path += "/{}" + (part.firstRange(of: "ending: \"").flatMap { Self.quoted(part[$0.upperBound...]) } ?? "")
        } else if !Self.pathless.contains(where: part.hasPrefix) {
            isRead = false
            path += "/\(part)"
        }
    }

    private static func argument(of part: Substring, after opening: String) -> Substring? {
        part.hasPrefix(opening) ? quoted(part.dropFirst(opening.count)) : nil
    }

    private static func quoted(_ text: Substring) -> Substring? { text.firstIndex(of: "\"").map { text[..<$0] } }
}

extension OpenAPI.Generator.Coverage.Route: CustomStringConvertible {

    var description: String { "\(method?.rawValue.uppercased() ?? "") \(path.isEmpty ? "/" : path)" }
}
