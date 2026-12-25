extension OpenAPI.Generator.Types {

    struct Root {

        let operation: String

        let place: String

        let schema: JSON_Schema
    }
}

extension OpenAPI.Generator.Types.Root {

    func below(_ schema: JSON_Schema, _ step: String) -> Self {
        Self(operation: operation, place: place + step, schema: schema)
    }
}
