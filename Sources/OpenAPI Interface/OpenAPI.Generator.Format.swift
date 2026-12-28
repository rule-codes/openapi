extension OpenAPI.Generator {

    struct Format: Hashable {

        let name: String

        let value: String

        let modules: Modules?

        var isOwn = false
    }
}

extension OpenAPI.Generator.Format {

    static let plain = "text"

    static let byte = Self(name: "byte", value: "IETF.RFC.`4648`.Base64.Bytes", modules: .named("IETF_RFC_4648"))

    static let base64url = Self(name: "base64url", value: "IETF.RFC.`4648`.Base64.URL.Bytes", modules: .named("IETF_RFC_4648"))

    static let number = Self(
        name: "decimal number",
        value: "JSON.Decimal",
        modules: Modules(type: "JSON_Decimal", json: "JSON_Decimal", form: "Form_Decimal"),
        isOwn: true
    )

    static let base64urlUnpadded = Self(
        name: "base64url-unpadded",
        value: "IETF.RFC.`4648`.Base64.URL.Unpadded",
        modules: .named("IETF_RFC_4648")
    )

    static let standard: [Self] = [
        .byte,
        .base64url,
        .base64urlUnpadded,
        Self(name: "date-time", value: "IETF.RFC.`3339`.DateTime", modules: .named("IETF_RFC_3339")),
        Self(name: "date", value: "IETF.RFC.`3339`.FullDate", modules: .named("IETF_RFC_3339")),
        Self(name: "time", value: "IETF.RFC.`3339`.FullTime", modules: .named("IETF_RFC_3339")),
        Self(
            name: "uuid",
            value: "IETF.RFC.`9562`.UUID",
            modules: Modules(type: "IETF_RFC_9562", json: "JSON_IETF_RFC_9562", form: "Form_IETF_RFC_4122")
        ),
        Self(name: "uri", value: "IETF.RFC.`3986`.URI", modules: .named("IETF_RFC_3986")),
        Self(name: "uri-template", value: "IETF.RFC.`6570`.Template", modules: .template),
        Self(name: "email", value: "Email::Email.Address", modules: Modules(type: "Email", json: "Email_JSON", form: "Email_Form")),
        Self(name: "hostname", value: "Domain::Domain", modules: .named("Domain")),
        Self(name: "ipv4", value: "IETF.RFC.`791`.IPv4.Address", modules: .named("IETF_RFC_791")),
        Self(name: "ipv6", value: "IETF.RFC.`4291`.IPv6.Address", modules: .named("IETF_RFC_4291")),
        Self(name: "decimal", value: "Decimal::Decimal.Format128", modules: .named("Decimal")),
        Self(name: "int64", value: "Int64", modules: nil),
        Self(name: "uint64", value: "UInt64", modules: nil),
        Self(name: "currency", value: "ISO.`4217`.Code", modules: .named("ISO_4217")),
        Self(name: "google-duration", value: "Google.ProtocolBuffers.Duration", modules: .googleProtocolBuffers),
        Self(name: "google-fieldmask", value: "Google.ProtocolBuffers.FieldMask", modules: .googleProtocolBuffers),
    ]

    static func canonical(_ name: String) -> String {
        switch name {
        case "base64", "bytes": "byte"
        case "field-mask": "google-fieldmask"
        case "dateTime": "date-time"
        default: name
        }
    }

    var isBytes: Bool { self == .byte || self == .base64url || self == .base64urlUnpadded }

    var type: String { isBytes || isOwn ? value : "Coder::Coder.Text<\(value)>" }
}
