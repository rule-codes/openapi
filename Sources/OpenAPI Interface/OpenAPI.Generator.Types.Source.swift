extension OpenAPI.Generator.Types {

    struct Source {

        let title: String?

        let constant: String?

        let extended: String?

        let property: String?
    }
}

extension OpenAPI.Generator.Types.Source {

    var names: [String?] { [title, constant, extended, property] }

    var first: String { title ?? constant ?? extended ?? "object" }
}

extension OpenAPI.Generator.Types {

    mutating func labels(
        of members: [JSON_Schema],
        told discriminator: IETF.RFC.`8259`.Value?
    ) throws(OpenAPI.Error) -> [String] {
        var kinds: [JSON_Schema.Kind?] = []
        for member in members { kinds.append(try schemas.kind(member)) }
        var labels: [String?] = []
        for (member, kind) in zip(members, kinds) {
            let isUnnamed = kind == .object && OpenAPI.Generator.Schemas.component(member) == nil
            labels.append(isUnnamed ? nil : try label(member, isAmbiguous: kinds.count { $0 == kind } > 1))
        }
        let given = labels
        for (index, member) in members.enumerated() {
            guard let label = given[index], given.count(where: { $0 == label }) > 1 else { continue }
            let name = OpenAPI.Generator.Schemas.component(member).map(Name.caseName) ?? Self.title(member)
            guard let name, !labels.contains(name) else { continue }
            labels[index] = name
        }
        let objects = members.indices.filter { kinds[$0] == .object }
        let sources = try sources(of: objects.map { members[$0] }, told: discriminator)
        let unnamed = zip(objects, sources).filter { labels[$0.0] == nil }.map { (index: $0.0, names: $0.1.names, first: $0.1.first) }
        for (index, names, _) in unnamed {
            labels[index] =
                names.indices.lazy.compactMap { level -> String? in
                    guard let name = names[level], !labels.contains(name) else { return nil }
                    return unnamed.count { $0.names[level] == name } == 1 ? name : nil
                }.first
        }
        for (index, _, first) in unnamed where labels[index] == nil { labels[index] = first }
        return labels.compactMap(\.self)
    }

    private mutating func sources(
        of objects: [JSON_Schema],
        told discriminator: IETF.RFC.`8259`.Value?
    ) throws(OpenAPI.Error) -> [Source] {
        var shapes: [Shape] = []
        var texts: [OpenAPI.Map<String>] = []
        var parents: [[String]] = []
        for object in objects {
            shapes.append(try schemas.shape(object))
            texts.append(try schemas.constants(object).reduce(into: [:]) { $0[$1.name] = $1.element.string })
            parents.append(OpenAPI.Generator.Schemas.extended(object))
        }
        let telling = Self.telling(texts, told: discriminator)
        let properties = Self.single(shapes.map(\.properties.names))
        let extended = Self.single(parents)
        return objects.indices.map { index in
            let own = objects.count > 1 ? shapes[index].properties.names.filter(properties.contains) : []
            return Source(
                title: Self.title(objects[index]),
                constant: telling.flatMap { texts[index][$0] }.flatMap(Self.spelled),
                extended: (parents[index].first(where: extended.contains) ?? parents[index].first).flatMap(Self.spelled),
                property: (own.first(where: shapes[index].required.contains) ?? own.first).flatMap(Self.spelled)
            )
        }
    }

    private static func single(_ lists: [[String]]) -> Set<String> {
        var counts: [String: Int] = [:]
        for name in lists.joined() { counts[name, default: 0] += 1 }
        return Set(counts.filter { $0.value == 1 }.keys)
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
        guard case .object(let object) = schema else { return nil }
        for case .title(let text) in object.keywords { return spelled(text) }
        return nil
    }

    private static func spelled(_ text: String) -> String? { Name(text).words.isEmpty ? nil : Name.caseName(text) }
}
