extension OpenAPI.Generator {

    enum Body {

        case none

        case record(Shape, Encoding)

        case value(JSON_Schema)

        case other(String)
    }
}

extension OpenAPI.Generator.Body {

    init(
        _ route: OpenAPI.Generator.Route,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) {
        self = .none
        for (type, media) in route.body {
            let encoding = Self.encoding(type, media)
            let schema = media.schema ?? .object(JSON_Schema.Object())
            let shape = try schemas.shape(schema)
            if shape.properties.isEmpty, route.method == .get || route.method == .delete { continue }
            switch encoding {
            case .form(_)? where shape.properties.isEmpty:
                self = .none
                return

            case let encoding?:
                self = shape.properties.isEmpty ? .value(schema) : .record(shape, encoding)
                return

            case nil:
                if case .none = self { self = .other(type) }
            }
        }
    }

    var isModelled: Bool {
        switch self {
        case .record, .value: true
        case .none, .other: false
        }
    }

    private static func encoding(_ type: String, _ media: OpenAPI.Media) -> OpenAPI.Generator.Encoding? {
        if type.contains("urlencoded") {
            return OpenAPI.Generator.Encoding((media.encoding ?? [:]).map { _, encoding in encoding.style })
        }
        return type.contains("json") ? .json : nil
    }
}
