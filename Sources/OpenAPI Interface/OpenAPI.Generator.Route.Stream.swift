extension OpenAPI.Generator.Route {

    struct Stream {

        let kind: OpenAPI.Generator.Profile.Stream.Kind

        let media: String

        let schema: JSON_Schema?

        let end: OpenAPI.Generator.Profile.Stream.End?

        let mark: Mark?

        let isAlone: Bool

        let isMarkup: Bool

        let layouts: [Layout]
    }
}

extension OpenAPI.Generator.Route.Stream {

    typealias Name = OpenAPI.Generator.Name

    static let ending = " (stream)"

    static func name(_ whole: String) -> String { whole == "callAsFunction" ? "stream" : whole + "Stream" }

    var accept: String { "HTTP.Header.Exact<HTTP.Router.Request>(.accept, .init(unchecked: \(Name.literal(media))))" }

    var text: String {
        if kind == .bytes {
            let (type, subtype) = (String(media.prefix { $0 != "/" }), String(media.drop { $0 != "/" }.dropFirst()))
            return ".init(.bytes(type: \(Name.literal(type)), subtype: \(Name.literal(subtype))))"
        }
        let stated = layouts.isEmpty ? "" : "([\(layouts.map(\.text).joined(separator: ", "))])"
        let framing = kind == .messages && layouts.isEmpty ? "messages()" : "\(kind.rawValue)\(stated)"
        return ".init(.\(framing)\(end.map { ", end: \($0.text)" } ?? ""))"
    }
}

extension OpenAPI.Generator.Route.Stream {

    private static func bytes(
        _ stated: OpenAPI.Generator.Profile.Stream,
        in contents: [OpenAPI.Map<OpenAPI.Media>],
        _ parameters: [OpenAPI.Parameter],
        _ body: OpenAPI.Map<OpenAPI.Media>,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> Finding {
        guard stated.part == nil, stated.end == nil else { return .refused(.unknown) }
        let types = contents.lazy.flatMap { $0 }.map { OpenAPI.Generator.Raw.essence($0.0) }
        guard let media = types.first(where: isRaw) else { return .refused(.unstated) }
        let mark = try Mark(stated.mark, parameters, body, &schemas)
        if mark == nil, stated.mark != nil { return .refused(.unknown) }
        return .stream(
            Self(
                kind: .bytes,
                media: media,
                schema: nil,
                end: nil,
                mark: mark,
                isAlone: types.allSatisfy(isRaw),
                isMarkup: false,
                layouts: []
            )
        )
    }

    private static func isRaw(_ essence: String) -> Bool {
        essence != "text/event-stream" && OpenAPI.Generator.Raw(reply: essence, format: "binary") != nil && !essence.contains("json")
            && essence.contains("/")
    }

    static func find(
        _ stated: OpenAPI.Generator.Profile.Stream?,
        in contents: [OpenAPI.Map<OpenAPI.Media>],
        _ parameters: [OpenAPI.Parameter],
        _ body: OpenAPI.Map<OpenAPI.Media>,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> Finding {
        typealias Kind = OpenAPI.Generator.Profile.Stream.Kind
        guard stated?.isOmitted != true else { return .none }
        if let stated, stated.kind == .bytes { return try bytes(stated, in: contents, parameters, body, &schemas) }
        let offered = contents.lazy.flatMap { $0 }.compactMap { type, media in Kind(media: type).map { (type, media, $0) } }
            .first { stated?.kind == nil || $0.2.media == stated?.kind?.media }
        guard stated != nil || offered != nil else { return .none }
        guard var kind = stated?.kind ?? offered?.2 else { return .refused(.unstated) }
        var schema = offered?.1.schema
        if let part = stated?.part {
            guard schemas.document.components?.schemas?[part] != nil else { return .refused(.unknown) }
            schema = OpenAPI.Generator.Schemas.named(part)
        }
        guard let schema, try schemas.isPart(schema) else {
            return offered.map { .untyped($0.0) } ?? .refused(.unstated)
        }
        if kind == .events, stated?.kind == nil, try schemas.isEvent(schema) { kind = .named }
        let mark = try Mark(stated?.mark, parameters, body, &schemas)
        if mark == nil, stated?.mark != nil { return .refused(.unknown) }
        let isMarkup = kind == .messages && offered?.1.extensions["x-parts"]?.string.map(OpenAPI.Generator.Raw.isXML) == true
        let isAlone = offered != nil && contents.allSatisfy { $0.names.allSatisfy { Kind(media: $0) != nil } }
        return .stream(
            Self(
                kind: kind,
                media: offered.map { OpenAPI.Generator.Raw.essence($0.0) } ?? kind.media,
                schema: schema,
                end: stated?.end,
                mark: mark,
                isAlone: isAlone,
                isMarkup: isMarkup,
                layouts: kind == .messages ? try schemas.layouts(schema, isMarkup: isMarkup) : []
            )
        )
    }
}
