extension OpenAPI.Generator.Types {

    struct Field {
        let key: String
        let name: String
        let type: String
        let optional: Bool
        var isKept = false
        var isRest = false
        var prefix: String?
        var constant: String?
        var isSensitive = false
        var deprecation: String?
    }
}
