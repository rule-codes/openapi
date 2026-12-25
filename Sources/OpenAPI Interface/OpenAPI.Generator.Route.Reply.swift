extension OpenAPI.Generator.Route {

    enum Reply: Equatable {

        case none

        case value(JSON_Schema)

        case markup(JSON_Schema)

        case raw(OpenAPI.Generator.Raw)

        case other(String)
    }
}

extension OpenAPI.Generator.Route.Reply {

    var schema: JSON_Schema? {
        switch self {
        case .value(let schema), .markup(let schema): schema
        case .none, .raw, .other: nil
        }
    }
}
