extension OpenAPI.Generator.Types {

    struct Member {
        let name: String
        let type: String
        let test: String
        let weight: (fixed: Int, required: Int)
        let schema: JSON_Schema
        var tag: String?
        var isSensitive: Bool
    }
}

extension OpenAPI.Generator.Types.Member {

    static func ranked(_ members: [Self]) -> [Self] {
        members.enumerated()
            .sorted { first, second in
                (second.element.weight.fixed, second.element.weight.required, first.offset)
                    < (first.element.weight.fixed, first.element.weight.required, second.offset)
            }
            .map(\.element)
    }
}
