extension OpenAPI.Generator.Tree {

    struct Below {

        private var any: Set<[Route.Word]> = []

        private var parameters: Set<[Route.Word]> = []

        private(set) var hasChange = false
    }
}

extension OpenAPI.Generator.Tree.Below {

    init(_ paths: OpenAPI.Paths, _ places: [[OpenAPI.Generator.Route.Word]]) {
        self.init()
        for (_, item) in paths.items {
            hasChange = hasChange || item.operations[.put] != nil || item.operations[.patch] != nil
        }
        for words in places {
            for index in words.indices.dropFirst() {
                let place = Array(words[..<index])
                any.insert(place)
                if words[index].literal == nil { parameters.insert(place) }
            }
        }
    }

    func hasAny(_ words: [OpenAPI.Generator.Route.Word]) -> Bool { any.contains(words) }

    func hasParameter(_ words: [OpenAPI.Generator.Route.Word]) -> Bool { parameters.contains(words) }
}
