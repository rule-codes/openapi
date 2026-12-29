extension OpenAPI.Generator.Types {

    struct Source {

        let title: String?

        let constant: String?

        let extended: String?

        let property: String?
    }
}

extension OpenAPI.Generator.Types.Source {

    static var levels: [KeyPath<Self, String?>] { [\.title, \.constant, \.extended, \.property] }

    var first: String { title ?? constant ?? extended ?? "object" }
}

extension OpenAPI.Generator.Types {

    mutating func labels(
        of members: [JSON_Schema],
        told discriminator: IETF.RFC.`8259`.Value?
    ) throws(OpenAPI.Error) -> [String] {
        var kinds: [JSON_Schema.Kind?] = []
        for member in members { kinds.append(try schemas.kind(member)) }
        var labels: [Int: String] = [:]
        for (index, (member, kind)) in zip(members, kinds).enumerated() {
            if kind == .object, OpenAPI.Generator.Schemas.component(member) == nil { continue }
            labels[index] = try label(member, isAmbiguous: kinds.count { $0 == kind } > 1)
        }
        let given = labels
        for (index, member) in members.enumerated() {
            guard let label = given[index], given.values.count(where: { $0 == label }) > 1 else { continue }
            let name = component(member).map { Name($0).property } ?? Self.title(member)
            guard let name, !labels.values.contains(name) else { continue }
            labels[index] = name
        }
        let objects = zip(members, kinds).enumerated().filter { $0.element.1 == .object }.map { (index: $0.offset, schema: $0.element.0) }
        let sources = try sources(of: objects.map(\.schema), told: discriminator)
        let unnamed = zip(objects, sources).filter { labels[$0.0.index] == nil }.map { (index: $0.0.index, source: $0.1) }
        let levels = Source.levels.map { level in
            (path: level, unique: Self.single(unnamed.map { [$0.source[keyPath: level]].compactMap(\.self) }))
        }
        for (index, source) in unnamed {
            labels[index] =
                levels.lazy.compactMap { level -> String? in
                    guard let name = source[keyPath: level.path], level.unique.contains(name), !labels.values.contains(name) else { return nil }
                    return name
                }.first
        }
        for (index, source) in unnamed where labels[index] == nil { labels[index] = source.first }
        return members.indices.compactMap { labels[$0] }
    }

    mutating func alone(_ object: JSON_Schema) throws(OpenAPI.Error) -> String {
        Source(
            title: Self.title(object),
            constant: try schemas.constants(object).compactMap(\.element.string).first.flatMap(Self.spelled),
            extended: OpenAPI.Generator.Schemas.extended(object).first.flatMap(Self.spelled),
            property: nil
        ).first
    }

    private mutating func sources(
        of objects: [JSON_Schema],
        told discriminator: IETF.RFC.`8259`.Value?
    ) throws(OpenAPI.Error) -> [Source] {
        var known: [(schema: JSON_Schema, shape: Shape, texts: OpenAPI.Map<String>, parents: [String])] = []
        for object in objects {
            let texts: OpenAPI.Map<String> = try schemas.constants(object).reduce(into: [:]) { $0[$1.name] = $1.element.string }
            known.append((object, try schemas.shape(object), texts, OpenAPI.Generator.Schemas.extended(object)))
        }
        let telling = Self.telling(known.map(\.texts), told: discriminator)
        let properties = Self.single(known.map(\.shape.properties.names))
        let extended = Self.single(known.map(\.parents))
        return known.map { object in
            let own = known.count > 1 ? object.shape.properties.names.filter(properties.contains) : []
            return Source(
                title: Self.title(object.schema),
                constant: telling.flatMap { object.texts[$0] }.flatMap(Self.spelled),
                extended: (object.parents.first(where: extended.contains) ?? object.parents.first).flatMap(Self.spelled),
                property: (own.first(where: object.shape.required.contains) ?? own.first).flatMap(Self.spelled)
            )
        }
    }

    private static func single(_ lists: [[String]]) -> Set<String> {
        var seen: Set<String> = []
        var again: Set<String> = []
        for name in lists.joined() where !seen.insert(name).inserted { again.insert(name) }
        return seen.subtracting(again)
    }

    private static func telling(_ texts: [OpenAPI.Map<String>], told discriminator: IETF.RFC.`8259`.Value?) -> String? {
        let stated = discriminator?.object?["propertyName"]?.string
        var told: OpenAPI.Map<Set<String>> = [:]
        for (name, text) in texts.joined() {
            if name == stated { return name }
            told[name] = (told[name] ?? []).union([text])
        }
        let most = told.reduce(0) { max($0, $1.element.count) }
        return told.first { $0.element.count == most }?.name
    }

    private static func title(_ schema: JSON_Schema) -> String? {
        guard case .object(let object) = schema,
            let title = object.keywords.lazy.compactMap({ keyword in if case .title(let text) = keyword { text } else { nil } }).first
        else { return nil }
        return spelled(title)
    }

    private static func spelled(_ text: String) -> String? { Name.isEmpty(text) ? nil : Name(text).property }
}
