extension OpenAPI.Generator.Route {

    enum Reply {

        case none

        case value(JSON_Schema)

        case other(String)
    }
}
