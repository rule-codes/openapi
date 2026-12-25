extension OpenAPI.Generator.Route {

    enum Reply: Equatable {

        case none

        case value(JSON_Schema)

        case raw(OpenAPI.Generator.Raw)

        case other(String)
    }
}
