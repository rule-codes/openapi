extension OpenAPI.Generator.Address {

    struct Template: CustomStringConvertible {

        let description: String
    }
}

extension OpenAPI.Generator.Address.Template {

    var path: OpenAPI.Path? { OpenAPI.Path(description) }
}
