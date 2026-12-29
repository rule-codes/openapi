extension OpenAPI.Server {

    var base: OpenAPI.Path {
        var rest = OpenAPI.Generator.Halves(template, at: "://")?.after.drop { $0 != "/" } ?? template[...]
        while rest.hasSuffix("/") { rest = rest.dropLast() }
        guard !rest.contains("{"), let path = OpenAPI.Path(String(rest)) else { return OpenAPI.Path([]) }
        return path
    }

    var origin: String? {
        guard let (scheme, authority) = parts else { return nil }
        guard !authority.isEmpty, !authority.contains("{") else { return nil }
        return "\(scheme)://\(authority)"
    }

    func prefix(before other: OpenAPI.Server?, knowing names: [String]) -> String? {
        guard origin == nil, let other, let (scheme, authority) = parts, let (otherScheme, otherAuthority) = other.parts,
            scheme == otherScheme, authority != otherAuthority, authority.hasSuffix(otherAuthority)
        else { return nil }
        let prefix = String(authority.dropLast(otherAuthority.count))
        guard let host = OpenAPI.Path.Segment(prefix) else { return nil }
        let names = Set(names.map { $0.lowercased() })
        let isKnown = host.parts.allSatisfy { part in
            if case .parameter(let name) = part { names.contains(name.lowercased()) } else { true }
        }
        return isKnown ? prefix : nil
    }

    func moved(from other: OpenAPI.Server?, knowing names: [String]) -> (host: String, from: String)? {
        guard origin == nil, let other, let (scheme, authority) = parts, let (otherScheme, otherAuthority) = other.parts,
            scheme == otherScheme, authority != otherAuthority,
            let own = OpenAPI.Path.Segment(String(authority)), let their = OpenAPI.Path.Segment(String(otherAuthority))
        else { return nil }
        let parameters = { (segment: OpenAPI.Path.Segment) in
            segment.parts.compactMap { part in if case .parameter(let name) = part { name } else { nil } }
        }
        let names = Set(names.map { $0.lowercased() })
        let shared = Set(parameters(their))
        let wanted = parameters(own)
        guard wanted.contains(where: shared.contains), wanted.allSatisfy({ shared.contains($0) || names.contains($0.lowercased()) })
        else { return nil }
        return (String(authority), String(otherAuthority))
    }

    private var parts: (scheme: Substring, authority: Substring)? {
        OpenAPI.Generator.Halves(template, at: "://").map { ($0.before, $0.after.prefix { $0 != "/" }) }
    }
}
