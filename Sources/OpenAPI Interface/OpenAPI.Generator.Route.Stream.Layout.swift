extension OpenAPI.Generator.Route.Stream {

    struct Layout {

        let event: String

        let payload: (kind: Payload, name: String)?

        let headers: [String]
    }
}

extension OpenAPI.Generator.Route.Stream.Layout {

    var text: String {
        let literal = OpenAPI.Generator.Name.literal
        var arguments: [String] = []
        if let payload { arguments.append("payload: .\(payload.kind.rawValue)(\(literal(payload.name)))") }
        if !headers.isEmpty { arguments.append("headers: [\(headers.map(literal).joined(separator: ", "))]") }
        return "\(literal(event)): .init(\(arguments.joined(separator: ", ")))"
    }
}

extension OpenAPI.Generator.Schemas {

    private static let place = "x-event"

    private static func place(_ schema: JSON_Schema) -> String? {
        guard case .object(let object) = schema else { return nil }
        for case .other(place, let value) in object.keywords { return value.string }
        return nil
    }

    mutating func layouts(_ schema: JSON_Schema, isMarkup: Bool) throws(OpenAPI.Error) -> [OpenAPI.Generator.Route.Stream.Layout] {
        var layouts: [OpenAPI.Generator.Route.Stream.Layout] = []
        for (event, schema) in try tags(try shape(schema).members) ?? [:] {
            var payload: (kind: OpenAPI.Generator.Route.Stream.Layout.Payload, name: String)?
            var headers: [String] = []
            for (key, property) in try shape(schema).properties {
                guard let place = Self.place(property) else { continue }
                let name = isMarkup ? try markup(property).name ?? key : key
                if isMarkup { try OpenAPI.Generator.Markup.check(name) }
                if place == "header" {
                    headers.append(name)
                } else {
                    let held = try shape(property)
                    payload = (held.kind != .string ? .value : held.stated?.isBytes == true ? .bytes : .text, name)
                }
            }
            if payload != nil || !headers.isEmpty { layouts.append(.init(event: event, payload: payload, headers: headers)) }
        }
        return layouts
    }
}
