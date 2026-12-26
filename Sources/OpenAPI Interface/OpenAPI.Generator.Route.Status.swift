extension OpenAPI.Generator.Route {

    struct Status {

        let code: String

        let reply: Reply
    }
}

extension OpenAPI.Generator.Route.Status {

    static let any = "2XX"

    var name: String {
        switch code {
        case "200": "ok"
        case "201": "created"
        case "202": "accepted"
        case "203": "nonAuthoritative"
        case "204": "noContent"
        case "205": "resetContent"
        case "206": "partialContent"
        case "207": "multiStatus"
        case "208": "alreadyReported"
        case "226": "imUsed"
        case Self.any: "success"
        default: "status\(code)"
        }
    }

    static func redirects(_ code: String) -> Bool { code.hasPrefix("3") && code != "304" }

    var isRedirect: Bool { Self.redirects(code) }

    var isEmptied: Bool { code == "204" || code == "205" }
}
