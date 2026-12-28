extension OpenAPI.Generator.Call {

    struct Input {

        let label: String

        let type: String

        let fields: [OpenAPI.Generator.Types.Parameter]?

        var isBuiltApart = false
    }
}
