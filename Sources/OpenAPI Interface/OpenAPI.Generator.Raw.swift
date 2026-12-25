extension OpenAPI.Generator {

    enum Raw {

        case text

        case octets
    }
}

extension OpenAPI.Generator.Raw {

    private static let opaque = ["application/pdf", "application/zip", "application/gzip", "image/", "audio/", "video/"]

    init?(reply type: String, format: String?) {
        if type.hasPrefix("text/") {
            self = .text
        } else if type.hasSuffix("-stream") || format == "binary" || Self.opaque.contains(where: type.hasPrefix) {
            self = .octets
        } else {
            return nil
        }
    }

    init?(body type: String) {
        if type.hasPrefix("text/plain") {
            self = .text
        } else if type == "application/octet-stream" {
            self = .octets
        } else {
            return nil
        }
    }

    var type: String {
        switch self {
        case .text: "String"
        case .octets: "[Byte]"
        }
    }

    var body: String {
        switch self {
        case .text: "HTTP.Body.Coded(HTTP.Body.Text())"
        case .octets: "HTTP.Body.Coded(HTTP.Body.Octets())"
        }
    }

    var reply: String {
        switch self {
        case .text: "HTTP.Reply.Text"
        case .octets: "HTTP.Reply.Octets"
        }
    }
}
