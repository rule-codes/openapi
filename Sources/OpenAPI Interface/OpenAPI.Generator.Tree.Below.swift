extension OpenAPI.Generator.Tree {

    struct Below {

        private var any: Set<String> = []

        private var parameters: Set<String> = []

        private(set) var hasChange = false
    }
}

extension OpenAPI.Generator.Tree.Below {

    init(_ paths: OpenAPI.Paths) {
        self.init()
        for (path, item) in paths.items {
            hasChange = hasChange || item.operations[.put] != nil || item.operations[.patch] != nil
            var parent = path[...]
            while let slash = parent.lastIndex(of: "/"), slash > parent.startIndex {
                let word = parent[parent.index(after: slash)...]
                parent = parent[..<slash]
                any.insert(String(parent))
                if word.hasPrefix("{") { parameters.insert(String(parent)) }
            }
        }
    }

    func hasAny(_ path: OpenAPI.Path) -> Bool { any.contains(path.description) }

    func hasParameter(_ path: OpenAPI.Path) -> Bool { parameters.contains(path.description) }
}
