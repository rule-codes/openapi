extension OpenAPI.Generator.Route {

    func sent(
        _ profile: OpenAPI.Generator.Profile,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> (main: Self, others: [Self]) {
        let chosen = try OpenAPI.Generator.Body(self, &schemas)
        guard let type = chosen.type(in: body), let content = OpenAPI.Generator.Body.Content(type) else {
            guard address.header == nil, address.mark == nil, streamed?.isAlone != true else { return (self, []) }
            return (self, versions.filter(\.differs).map { answering($0, profile) })
        }
        var main = self
        main.parameters = Self.kept(parameters, sending: type)
        guard address.header == nil, address.mark == nil, method != .head else { return (main, []) }
        var others: [Self] = []
        var taken = [content]
        var essences = [OpenAPI.Generator.Raw.essence(type)]
        var covered = content == .json ? [body[type]?.schema] : []
        for (other, media) in body {
            guard let kind = OpenAPI.Generator.Body.Content(other) else { continue }
            let essence = OpenAPI.Generator.Raw.essence(other)
            var word = kind.word
            if kind == .json {
                guard !essences.contains(essence), !covered.contains(media.schema) else { continue }
                if covered.isEmpty {
                    covered.append(media.schema)
                    guard try Self.differs(kind, media, from: content, body[type], &schemas) else { continue }
                } else {
                    covered.append(media.schema)
                    if essence != "application/json" { word = OpenAPI.Generator.Body.Content.version(essence) }
                }
            } else {
                guard !taken.contains(kind), try Self.differs(kind, media, from: content, body[type], &schemas) else { continue }
            }
            taken.append(kind)
            essences.append(essence)
            others.append(try variant(sending: other, media, as: kind, word, profile, &schemas))
        }
        for version in versions where version.differs && streamed?.isAlone != true && !essences.contains(version.type) {
            others.append(answering(version, profile))
        }
        return (main, others)
    }

    private func variant(
        sending type: String,
        _ media: OpenAPI.Media,
        as content: OpenAPI.Generator.Body.Content,
        _ word: String,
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
        if let version = versions.first(where: { $0.type == header.value }), version.differs || versioned != nil { variant.answer(version) }
        variant.name = profile.operations[variant.key] ?? named(word)
        if let mark = streamed?.mark, !mark.isQuery, try OpenAPI.Generator.Body(variant, &schemas).shape == nil {
            variant.stream = .none
        }
        return variant
    }

    private func answering(_ version: Version, _ profile: OpenAPI.Generator.Profile) -> Self {
        var variant = self
        variant.variant = key
        variant.answer(version)
        for (type, media) in body where OpenAPI.Generator.Raw.essence(type) == version.type {
            variant.body = [type: media]
            variant.parameters = Self.kept(parameters, sending: type)
        }
        variant.address.header = (name: "Accept", value: version.type)
        variant.versioned = nil
        variant.stream = .none
        variant.name = profile.operations[variant.key] ?? named(OpenAPI.Generator.Body.Content.version(version.type))
        return variant
    }

    private mutating func answer(_ version: Version) {
        statuses = version.statuses
        reply = Self.reply(version.statuses)
        versioned = version.type
    }

    private func named(_ word: String) -> String {
        name == "callAsFunction" ? OpenAPI.Generator.Name(word).property : name + word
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
