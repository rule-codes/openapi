extension OpenAPI.Generator {

    struct Call {

        let route: Route

        let name: String

        let parameters: [Parameter]

        let inputs: [Input]

        let result: String
    }
}

extension OpenAPI.Generator.Call {

    var signature: [String] {
        parameters.map { "\($0.label): \($0.type)" } + inputs.map { "_ \($0.label): \($0.type)" }
    }

    var record: String {
        let labels = parameters.map { $0.label.replacing("`", with: "") + ":" } + inputs.map { _ in "_:" }
        let place = route.place.map { OpenAPI.Generator.Name($0).property }
        return (place + [name]).joined(separator: ".") + "(\(labels.joined()))"
    }

    var steps: [OpenAPI.Generator.Route.Word] {
        route.isAction && route.name != "callAsFunction" ? route.words.dropLast() : route.words
    }
}
