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
}
