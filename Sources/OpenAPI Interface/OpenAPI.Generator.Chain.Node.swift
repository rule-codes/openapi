extension OpenAPI.Generator.Chain {

    struct Node {

        private(set) var calls: [Call] = []

        private(set) var words: [String] = []

        private(set) var children: [String: Node] = [:]

        private(set) var steps: [Step] = []
    }
}

extension OpenAPI.Generator.Chain.Node {

    mutating func insert(
        _ call: OpenAPI.Generator.Call,
        _ words: ArraySlice<OpenAPI.Generator.Route.Word>,
        _ profile: OpenAPI.Generator.Profile
    ) {
        switch words.first {
        case nil:
            calls.append(call)

        case .literal(let text)?:
            let word = profile.steps[OpenAPI.Generator.Route.entry(call.steps[...words.startIndex], profile)] ?? text
            if children[word] == nil { self.words.append(word) }
            children[word, default: Self()].insert(call, words.dropFirst(), profile)

        case .parameter?:
            let names = words.prefix { $0.literal == nil }.map(\.name)
            let index =
                steps.firstIndex { $0.names == names }
                ?? {
                    let place = call.steps[..<words.startIndex] + words.prefix(names.count)
                    let entry = OpenAPI.Generator.Route.entry(place, profile)
                    steps.append(Step(names: names, entry: entry, given: profile.steps[entry], node: Self()))
                    return steps.endIndex - 1
                }()
            steps[index].node.insert(call, words.dropFirst(names.count), profile)
        }
    }

    var first: OpenAPI.Generator.Call? {
        calls.first ?? words.lazy.compactMap { children[$0]?.first }.first ?? steps.lazy.compactMap(\.node.first).first
    }
}
