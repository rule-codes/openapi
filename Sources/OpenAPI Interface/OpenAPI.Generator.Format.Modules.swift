extension OpenAPI.Generator.Format {

    struct Modules: Hashable {

        let type: String

        let json: String

        let form: String

        var passing: Passing = .passed
    }
}

extension OpenAPI.Generator.Format.Modules {

    static let template = Self(type: "IETF_RFC_6570", json: "JSON_IETF_RFC_6570", form: "Form_IETF_RFC_6570", passing: .kept)

    static func named(_ name: String) -> Self {
        Self(type: name, json: "JSON_\(name)", form: "Form_\(name)")
    }

    static let googleProtocolBuffers = Self(
        type: "Google_Protocol_Buffers",
        json: "Google_Protocol_Buffers_JSON",
        form: "Google_Protocol_Buffers_Form"
    )
}
