extension OpenAPI.Server {

    var base: OpenAPI.Path {
        var rest = Substring(template)
        if let scheme = template.firstRange(of: "://") {
            let authority = template[scheme.upperBound...]
            rest = authority.firstIndex(of: "/").map { authority[$0...] } ?? ""
        }
        while rest.hasSuffix("/") { rest = rest.dropLast() }
        guard !rest.contains("{"), let path = OpenAPI.Path(String(rest)) else { return OpenAPI.Path([]) }
        return path
    }

    var origin: String? {
        guard let scheme = template.firstRange(of: "://") else { return nil }
        let authority = template[scheme.upperBound...].prefix { $0 != "/" }
        guard !authority.isEmpty, !authority.contains("{") else { return nil }
        return String(template[..<scheme.upperBound]) + authority
    }
}
