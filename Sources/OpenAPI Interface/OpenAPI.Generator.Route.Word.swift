extension OpenAPI.Generator.Route {

    enum Word: Hashable {

        case literal(String)

        case parameter(String)
    }
}

extension OpenAPI.Generator.Route.Word {

    init?(_ segment: OpenAPI.Path.Segment) {
        guard segment.parts.count == 1 else { return nil }
        switch segment.parts[0] {
        case .literal(let text): self = .literal(text)
        case .parameter(let name): self = .parameter(name)
        }
    }

    var literal: String? {
        guard case .literal(let text) = self else { return nil }
        return text
    }

    var name: String {
        switch self {
        case .literal(let text): text
        case .parameter(let name): name
        }
    }
}
