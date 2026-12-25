extension OpenAPI.Generator.Route {

    enum Word: Hashable {

        case literal(String)

        case parameter(String)
    }
}

extension OpenAPI.Generator.Route.Word {

    var literal: String? {
        guard case .literal(let text) = self else { return nil }
        return text
    }

    var description: String {
        switch self {
        case .literal(let text): text
        case .parameter(let name): "{\(name)}"
        }
    }

    var name: String {
        switch self {
        case .literal(let text): text
        case .parameter(let name): name
        }
    }
}
