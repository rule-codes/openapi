extension OpenAPI.Generator {

    enum Format: String, CaseIterable {

        case byte

        case base64url

        case dateTime = "date-time"

        case date

        case time

        case uuid

        case uri

        case template = "uri-template"

        case email

        case hostname

        case ipv4

        case ipv6

        case decimal

        case int64

        case currency
    }
}

extension OpenAPI.Generator.Format {

    static let plain = "text"

    init?(name: String) {
        switch name {
        case "base64": self = .byte
        case "dateTime": self = .dateTime
        default: self.init(rawValue: name)
        }
    }

    var type: String {
        switch self {
        case .byte, .base64url: value
        default: "Coder::Coder.Text<\(value)>"
        }
    }

    var value: String {
        switch self {
        case .byte: "IETF.RFC.`4648`.Base64.Bytes"
        case .base64url: "IETF.RFC.`4648`.Base64.URL.Bytes"
        case .dateTime: "IETF.RFC.`3339`.DateTime"
        case .date: "IETF.RFC.`3339`.FullDate"
        case .time: "IETF.RFC.`3339`.FullTime"
        case .uuid: "IETF.RFC.`9562`.UUID"
        case .uri: "IETF.RFC.`3986`.URI"
        case .template: "IETF.RFC.`6570`.Template"
        case .email: "Email::Email.Address"
        case .hostname: "Domain::Domain"
        case .ipv4: "IETF.RFC.`791`.IPv4.Address"
        case .ipv6: "IETF.RFC.`4291`.IPv6.Address"
        case .decimal: "Decimal::Decimal.Format128"
        case .int64: "Int64"
        case .currency: "ISO.`4217`.Code"
        }
    }

    var modules: (type: String, json: String, form: String)? {
        switch self {
        case .byte, .base64url: Self.modules("IETF_RFC_4648")
        case .dateTime, .date, .time: Self.modules("IETF_RFC_3339")
        case .uuid: ("IETF_RFC_9562", "JSON_IETF_RFC_9562", "Form_IETF_RFC_4122")
        case .uri: Self.modules("IETF_RFC_3986")
        case .template: Self.modules("IETF_RFC_6570")
        case .email: ("Email", "Email_JSON", "Email_Form")
        case .hostname: Self.modules("Domain")
        case .ipv4: Self.modules("IETF_RFC_791")
        case .ipv6: Self.modules("IETF_RFC_4291")
        case .decimal: Self.modules("Decimal")
        case .int64: nil
        case .currency: Self.modules("ISO_4217")
        }
    }

    private static func modules(_ name: String) -> (type: String, json: String, form: String) {
        (name, "JSON_\(name)", "Form_\(name)")
    }
}
