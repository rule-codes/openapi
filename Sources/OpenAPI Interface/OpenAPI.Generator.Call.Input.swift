extension OpenAPI.Generator.Call {

    struct Input {

        let label: String

        let type: String

        let fields: [(label: String, declaration: String)]?
    }
}
