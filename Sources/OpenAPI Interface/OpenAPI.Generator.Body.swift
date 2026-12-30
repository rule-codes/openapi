extension OpenAPI.Generator {

    enum Body {

        case none

        case record(Shape, Encoding, media: String)

        case upload(Shape, files: [(name: String, isList: Bool)], Encoding, json: [String: Bool])

        case value(JSON_Schema, media: String)

        case related(JSON_Schema, media: String)

        case query(Shape)

        case markup(JSON_Schema, root: String, media: String, isRequired: Bool)

        case raw(Raw)

        case media

        case other(String)
    }
}

extension OpenAPI.Generator.Body {

    init(
        _ route: OpenAPI.Generator.Route,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) {
        self = .none
        let isOpen = try Self.isOpenMultipart(route.body, &schemas)
        let isRanged = try Self.isRangedFile(route.body, &schemas)
        if isOpen || isRanged || Self.isMedia(route.body.names) {
            self = .media
            return
        }
        for (type, media) in route.body where type.hasPrefix("multipart/form-data") {
            if try Self.offersBytes(media, &schemas), let upload = try Self.upload(media, &schemas) {
                self = upload
                return
            }
        }
        var fallback: Self?
        var markup: Self?
        for (type, media) in route.body {
            if OpenAPI.Generator.Raw.essence(type) == "multipart/related", let related = try Self.related(type, media, &schemas) {
                self = related
                return
            }
            if type.hasPrefix("multipart/form-data"), let upload = try Self.upload(media, &schemas) {
                fallback = upload
                continue
            }
            if let raw = OpenAPI.Generator.Raw(body: type) {
                fallback = fallback ?? .raw(raw)
                continue
            }
            if OpenAPI.Generator.Raw.isXML(type), let schema = media.schema, let root = try schemas.root(schema) {
                markup = markup ?? .markup(schema, root: root, media: type, isRequired: route.requiresBody)
                continue
            }
            let schema = media.schema ?? .object(JSON_Schema.Object())
            var encoding = Self.encoding(type, media)
            if encoding == .json { encoding = try schemas.encoding(of: schema, as: type) }
            let shape = try schemas.shape(schema)
            if shape.kind == .string, OpenAPI.Generator.Body.Content(type) == .lines,
                let raw = OpenAPI.Generator.Raw(lines: type)
            {
                fallback = fallback ?? .raw(raw)
                continue
            }
            if shape.properties.isEmpty, shape.items == nil, [.get, .delete, .head].contains(route.method) { continue }
            switch encoding {
            case .query?:
                var asked = shape
                for mark in route.marks { asked.properties[mark.name] = nil }
                self = .query(asked)
                return

            case .form(_)? where shape.properties.isEmpty:
                self = .none
                return

            case let encoding?:
                let isRecord = !shape.properties.isEmpty || shape.kind == .object && shape.additional == .boolean(false)
                self = isRecord ? .record(shape, encoding, media: type) : .value(schema, media: type)
                return

            case nil:
                if case .none = self { self = .other(type) }
            }
        }
        if let chosen = fallback ?? markup { self = chosen }
    }

    private static func isMedia(_ types: [String]) -> Bool {
        types.contains("application/octet-stream") && types.contains { $0.hasPrefix("text/plain") }
            && types.contains { $0.contains("json") }
    }

    private static func isRangedFile(
        _ body: OpenAPI.Map<OpenAPI.Media>,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> Bool {
        guard body.names.count == 1, let type = body.names.first, let schema = body[type]?.schema else { return false }
        guard OpenAPI.Generator.Raw.essence(type).hasSuffix("/*") else { return false }
        return try schemas.isFile(schema)
    }

    private static func isOpenMultipart(
        _ body: OpenAPI.Map<OpenAPI.Media>,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> Bool {
        guard body.names.count == 1, let type = body.names.first, let schema = body[type]?.schema else { return false }
        guard type.hasPrefix("multipart/"), !type.hasPrefix("multipart/form-data") else { return false }
        return try schemas.isFile(schema)
    }

    func type(in body: OpenAPI.Map<OpenAPI.Media>) -> String? {
        switch self {
        case .record(_, _, let media), .value(_, let media), .related(_, let media), .markup(_, _, let media, _): media
        case .upload: body.names.first { $0.hasPrefix("multipart/form-data") }
        case .query: body.names.first { $0.contains("urlencoded") }
        case .raw(let raw): body.names.first { OpenAPI.Generator.Raw(body: $0) == raw || OpenAPI.Generator.Raw(lines: $0) == raw }
        case .none, .media, .other: nil
        }
    }

    static func holdsFiles(
        _ schema: JSON_Schema?,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> Bool {
        let shape = try schemas.shape(schema ?? .object(JSON_Schema.Object()))
        return try !files(of: shape, &schemas).isEmpty
    }

    private static func files(
        of shape: OpenAPI.Generator.Shape,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> [(name: String, isList: Bool)] {
        var files: [(name: String, isList: Bool)] = []
        for (name, property) in shape.properties {
            if let items = try schemas.shape(schemas.present(property)).items, try schemas.isFile(items) {
                files.append((name, true))
            } else if try schemas.isFile(property) {
                files.append((name, false))
            }
        }
        return files
    }

    private static func offersBytes(
        _ media: OpenAPI.Media,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> Bool {
        let shape = try schemas.shape(media.schema ?? .object(JSON_Schema.Object()))
        for (_, property) in shape.properties where try schemas.isEitherBytes(property) { return true }
        return false
    }

    private static func related(
        _ type: String,
        _ media: OpenAPI.Media,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> Self? {
        let shape = try schemas.shape(media.schema ?? .object(JSON_Schema.Object()))
        let parts = shape.properties.map(\.element)
        guard parts.count == 2, try !schemas.isFile(parts[0]), try schemas.isFile(parts[1]) else { return nil }
        return .related(parts[0], media: type)
    }

    private static func upload(
        _ media: OpenAPI.Media,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> Self? {
        let shape = try schemas.shape(media.schema ?? .object(JSON_Schema.Object()))
        guard !shape.properties.isEmpty else { return nil }
        let files = try Self.files(of: shape, &schemas)
        let styles = (media.encoding ?? [:]).map { _, encoding in encoding.style }
        var json: [String: Bool] = [:]
        for (name, property) in shape.properties where !files.contains(where: { $0.name == name }) {
            let stated = media.encoding?[name]
            guard stated?.style == nil, stated?.explode == nil else { continue }
            if let type = stated?.type {
                if type.contains("json") { json[name] = try schemas.kind(property) != .string }
            } else if try schemas.isObject(property) {
                json[name] = true
            }
        }
        return .upload(shape, files: files, OpenAPI.Generator.Encoding(styles), json: json)
    }

    static func texts(
        of shape: OpenAPI.Generator.Shape,
        _ media: OpenAPI.Media?,
        _ encoding: OpenAPI.Generator.Encoding,
        in space: String,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> [String: String] {
        guard encoding.isForm else { return [:] }
        var texts: [String: String] = [:]
        for (name, property) in shape.properties {
            let stated = media?.encoding?[name]
            guard stated?.style == nil, stated?.explode == nil, stated?.type?.contains("json") == true else { continue }
            if try schemas.kind(property) != .string { texts[name] = "\(space).Encoded" }
        }
        return texts
    }

    var shape: OpenAPI.Generator.Shape? {
        switch self {
        case .record(let shape, _, _), .upload(let shape, _, _, _), .query(let shape): shape
        case .none, .value, .related, .markup, .raw, .media, .other: nil
        }
    }

    mutating func remove(_ property: String) {
        switch self {
        case .record(let shape, let encoding, let media): self = .record(shape.without(property), encoding, media: media)
        case .upload(let shape, let files, let encoding, let json): self = .upload(shape.without(property), files: files, encoding, json: json)
        case .none, .value, .related, .query, .markup, .raw, .media, .other: break
        }
    }

    var isModelled: Bool {
        switch self {
        case .record, .upload, .value, .related, .query, .markup, .raw, .media: true
        case .none, .other: false
        }
    }

    var isRecord: Bool {
        switch self {
        case .record, .upload, .query, .markup: true
        case .none, .value, .related, .raw, .media, .other: false
        }
    }

    private static func encoding(_ type: String, _ media: OpenAPI.Media) -> OpenAPI.Generator.Encoding? {
        if type.contains("urlencoded") {
            if media.extensions["x-style"]?.string == "dotted" { return .query }
            return OpenAPI.Generator.Encoding((media.encoding ?? [:]).map { _, encoding in encoding.style })
        }
        return type.contains("json") ? .json : nil
    }
}
