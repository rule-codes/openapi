extension OpenAPI.Generator.Format {

    struct Modules: Hashable {

        let type: String

        let json: String

        let form: String
    }
}

extension OpenAPI.Generator.Format.Modules {

    static func named(_ name: String) -> Self {
        Self(type: name, json: "JSON_\(name)", form: "Form_\(name)")
    }
}
