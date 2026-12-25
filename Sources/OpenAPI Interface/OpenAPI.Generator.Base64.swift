extension OpenAPI.Generator {

    enum Base64: CaseIterable {

        case standard

        case url
    }
}

extension OpenAPI.Generator.Base64 {

    static let module = "IETF.RFC.`4648`"

    init?(_ name: String) {
        switch name {
        case "byte", "base64": self = .standard
        case "base64url": self = .url
        default: return nil
        }
    }

    var type: String {
        switch self {
        case .standard: "\(Self.module).Base64.Bytes"
        case .url: "\(Self.module).Base64.URL.Bytes"
        }
    }
}
