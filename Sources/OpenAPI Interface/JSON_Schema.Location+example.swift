extension JSON_Schema.Location {

    var isExample: Bool {
        var isName = false
        for token in tokens {
            if isName {
                isName = false
                continue
            }
            switch token {
            case "example", "examples", "default", "x-example": return true

            case "$defs", "callbacks", "content", "definitions", "dependentSchemas", "encoding", "headers", "links",
                "parameters", "pathItems", "paths", "patternProperties", "properties", "requestBodies", "responses",
                "schemas", "securityDefinitions", "securitySchemes", "variables":
                isName = true

            default: break
            }
        }
        return false
    }
}
