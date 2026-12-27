extension OpenAPI.Generator.Route {

    func sent(
        _ profile: OpenAPI.Generator.Profile,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> (main: Self, others: [Self]) {
        let chosen = try OpenAPI.Generator.Body(self, &schemas)
        guard let type = chosen.type(in: body), let content = OpenAPI.Generator.Body.Content(type) else { return (self, []) }
        var main = self
        main.parameters = Self.kept(parameters, sending: type)
        guard address.header == nil, address.mark == nil, method != .head else { return (main, []) }
        var others: [Self] = []
        var taken = [content]
        for (other, media) in body {
            guard let kind = OpenAPI.Generator.Body.Content(other), !taken.contains(kind),
                try Self.differs(kind, media, from: content, body[type], &schemas)
            else { continue }
            taken.append(kind)
            others.append(try variant(sending: other, media, as: kind, profile, &schemas))
        }
        return (main, others)
    }

    private func variant(
        sending type: String,
        _ media: OpenAPI.Media,
        as content: OpenAPI.Generator.Body.Content,
        _ profile: OpenAPI.Generator.Profile,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> Self {
        var variant = self
        variant.variant = key
        variant.body = [type: media]
        variant.parameters = Self.kept(parameters, sending: type)
        let header = (name: "Content-Type", value: OpenAPI.Generator.Raw.essence(type))
        if content == .multipart {
            variant.address.mark = "\(header.name)=\(header.value)"
        } else {
            variant.address.header = header
        }
        variant.name =
            profile.operations[variant.key]
            ?? (name == "callAsFunction" ? OpenAPI.Generator.Name(content.word).property : name + content.word)
        if let mark = streamed?.mark, !mark.isQuery, try OpenAPI.Generator.Body(variant, &schemas).shape == nil {
            variant.stream = .none
        }
        return variant
    }

    private static func differs(
        _ content: OpenAPI.Generator.Body.Content,
        _ media: OpenAPI.Media,
        from main: OpenAPI.Generator.Body.Content,
        _ stated: OpenAPI.Media?,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> Bool {
        if content.isFormat || main.isFormat { return true }
        guard media.schema != stated?.schema else { return false }
        guard content.isStructured && main.isStructured else { return true }
        let one = try OpenAPI.Generator.Body.holdsFiles(media.schema, &schemas)
        let other = try OpenAPI.Generator.Body.holdsFiles(stated?.schema, &schemas)
        return one != other
    }

    private static func kept(_ parameters: [OpenAPI.Parameter], sending type: String) -> [OpenAPI.Parameter] {
        let essence = OpenAPI.Generator.Raw.essence(type)
        return parameters.filter { parameter in
            guard let types = parameter.extensions["x-content-types"]?.array else { return true }
            return types.contains { $0.string == essence }
        }
    }
}
