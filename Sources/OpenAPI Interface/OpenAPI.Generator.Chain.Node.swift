extension OpenAPI.Generator.Chain {

    struct Node {

        private(set) var calls: [Call] = []

        private(set) var words: [String] = []

        private(set) var children: [String: Node] = [:]

        private(set) var steps: [Step] = []
    }
}

extension OpenAPI.Generator.Chain.Node {

    mutating func insert(_ call: OpenAPI.Generator.Call, _ words: ArraySlice<OpenAPI.Generator.Route.Word>) {
        switch words.first {
        case nil:
            calls.append(call)

        case .literal(let word)?:
            if children[word] == nil { self.words.append(word) }
            children[word, default: Self()].insert(call, words.dropFirst())

        case .parameter?:
            let names = words.prefix { $0.literal == nil }.map(\.name)
            let index =
                steps.firstIndex { $0.names == names }
                ?? {
                    steps.append(Step(names: names, node: Self()))
                    return steps.count - 1
                }()
            steps[index].node.insert(call, words.dropFirst(names.count))
        }
    }

    var first: OpenAPI.Generator.Call? {
        calls.first ?? words.lazy.compactMap { children[$0]?.first }.first ?? steps.lazy.compactMap(\.node.first).first
    }
}
