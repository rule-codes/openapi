extension OpenAPI.Generator {

    enum Raw: Equatable {

        case text

        case octets

        case media(type: String, subtype: String)
    }
}

extension OpenAPI.Generator.Raw {

    private static let opaque = ["application/pdf", "application/zip", "application/gzip", "image/", "audio/", "video/"]

    init?(reply type: String, format: String?) {
        let essence = Self.essence(type)
        guard !Self.isXML(type) || format == "binary" else { return nil }
        if essence.hasPrefix("text/") {
            self = .text
        } else if essence == "application/octet-stream" {
            self = .octets
        } else if !Self.isModelled(essence), let media = Self.media(essence) {
            self = media
        } else if essence.hasSuffix("-stream") || format == "binary" || Self.opaque.contains(where: essence.hasPrefix) {
            self = .octets
        } else {
            return nil
        }
    }

    init?(body type: String) {
        let essence = Self.essence(type)
        guard !Self.isXML(type), !Self.isModelled(essence) else { return nil }
        if essence == "text/plain" {
            self = .text
        } else if essence == "application/octet-stream" {
            self = .octets
        } else if let media = Self.media(essence) {
            self = media
        } else {
            return nil
        }
    }

    init?(lines type: String) {
        guard let media = Self.media(Self.essence(type)) else { return nil }
        self = media
    }

    static func essence(_ type: String) -> String {
        String(type.prefix { $0 != ";" }.filter { !$0.isWhitespace }).lowercased()
    }

    static func isXML(_ type: String) -> Bool {
        let essence = essence(type)
        return essence.hasSuffix("/xml") || essence.hasSuffix("+xml")
    }

    private static func isModelled(_ essence: String) -> Bool {
        essence.contains("json") || essence.contains("urlencoded") || essence.hasPrefix("multipart/")
    }

    private static func media(_ essence: String) -> Self? {
        let names = essence.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        guard names.count == 2, names.allSatisfy(isName) else { return nil }
        return .media(type: names[0], subtype: names[1])
    }

    private static func isName(_ name: String) -> Bool {
        guard let first = name.first, first.isASCII, first.isLetter || first.isNumber else { return false }
        return name.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || "!#$&-^_.+".contains($0)) }
    }

    var type: String {
        switch self {
        case .text: "String"
        case .octets, .media: "[Byte]"
        }
    }

    var body: String {
        switch self {
        case .text: "HTTP.Body.Coded(HTTP.Body.Text())"
        case .octets: "HTTP.Body.Coded(HTTP.Body.Octets())"

        case .media(let type, let subtype):
            "HTTP.Body.Coded(HTTP.Body.Octets(\(Self.arguments(type, subtype))))"
        }
    }

    var reply: String {
        switch self {
        case .text: "HTTP.Reply.Text"
        case .octets, .media: "HTTP.Reply.Octets"
        }
    }

    var answer: String {
        switch self {
        case .text, .octets: "\(reply)()"
        case .media(let type, let subtype): "\(reply)(\(Self.arguments(type, subtype)))"
        }
    }

    var accept: String? {
        guard case .media(let type, let subtype) = self else { return nil }
        return "HTTP.Header.Exact<HTTP.Router.Request>(.accept, .init(unchecked: \"\(type)/\(subtype)\"))"
    }

    private static func arguments(_ type: String, _ subtype: String) -> String {
        "type: \"\(type)\", subtype: \"\(subtype)\""
    }
}
