extension OpenAPI.Generator.Types {

    struct Member {
        let name: String
        let type: String
        let test: String
        let weight: Int
        let schema: JSON_Schema
        var tag: String?
        var isSensitive = false
    }
}
