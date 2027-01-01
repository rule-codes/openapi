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

            default: isName = Self.holdsNames(token)
            }
        }
        return false
    }

    static func holdsNames(_ member: String) -> Bool {
        switch member {
        case "$defs", "callbacks", "content", "definitions", "dependentSchemas", "encoding", "headers", "links",
            "parameters", "pathItems", "paths", "patternProperties", "properties", "requestBodies", "responses",
            "schemas", "securityDefinitions", "securitySchemes", "variables":
            true

        default: false
        }
    }
}
