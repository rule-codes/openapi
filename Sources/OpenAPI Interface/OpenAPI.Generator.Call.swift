extension OpenAPI.Generator {

    struct Call {

        let route: Route

        let name: String

        let parameters: [Parameter]

        let inputs: [Input]

        let answer: Answer

        let stream: Route.Stream?

        let given: String?
    }
}

extension OpenAPI.Generator.Call {

    typealias Route = OpenAPI.Generator.Route

    var signature: [String] {
        parameters.map { "\($0.label): \($0.type)" } + inputs.map { "_ \($0.label): \($0.type)" }
    }

    var key: String { route.key + (stream?.isAlone == false ? Route.Stream.ending : "") }

    var fixed: [(name: String, value: String)] {
        guard let stream else { return route.fixed }
        let name = stream.mark?.name
        return route.fixed.filter { $0.name != name || stream.mark?.isQuery != true } + (stream.mark.flatMap { $0.isQuery ? [$0.fixed] : nil } ?? [])
    }

    var target: String {
        let place = route.place.map { OpenAPI.Generator.Name.escaped(OpenAPI.Generator.Name($0).property) }
        let own = name == "callAsFunction" ? [] : [OpenAPI.Generator.Name.escaped(name)]
        return (["self.contract"] + place + own).joined(separator: ".")
    }

    var step: String { stream?.isAlone == false ? given ?? Route.Stream.name(route.name) : route.name }

    var record: String {
        let labels = parameters.map { $0.label.substituting("`", with: "") + ":" } + inputs.map { _ in "_:" }
        let place = route.place.map { OpenAPI.Generator.Name($0).property }
        return (place + [name]).joined(separator: ".") + "(\(labels.joined()))"
    }

    var steps: [OpenAPI.Generator.Route.Word] {
        route.isAction ? route.words.dropLast() : route.words
    }
}
