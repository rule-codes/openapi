extension OpenAPI.Generator {

    struct Route {

        let method: OpenAPI.Method

        let path: OpenAPI.Path

        var address: OpenAPI.Generator.Address

        let argument: String?

        let fixed: [(name: String, value: String)]

        let base: OpenAPI.Path

        let origin: String?

        let prefix: String?

        let host: (host: String, from: String)?

        let signing: String?

        let words: [Word]

        var place: [String]

        var name: String

        let isAction: Bool

        var parameters: [OpenAPI.Parameter]

        var body: OpenAPI.Map<OpenAPI.Media>

        let requiresBody: Bool

        let marks: [(name: String, value: String)]

        var reply: Reply

        var versioned: String?

        var statuses: [Status]

        let versions: [Version]

        let headers: [OpenAPI.Parameter]

        let untyped: [OpenAPI.Generator.Gap.Kind]

        let lists: Bool

        let isDoubtful: Bool

        var stream: Stream.Finding

        let refusesSuccess: Bool

        let isDeprecated: Bool

        let deprecation: String?

        let soap: Soap?

        var variant: String?
    }
}

extension OpenAPI.Generator.Route {

    private static let ignoredHeaders: Set<String> = ["accept", "content-type", "authorization"]

    static func headers(_ parameters: [OpenAPI.Parameter], omitting omitted: [String]) -> [OpenAPI.Parameter] {
        kept(asked(parameters), omitting: omitted)
    }

    static func kept(_ parameters: [OpenAPI.Parameter], omitting omitted: [String]) -> [OpenAPI.Parameter] {
        declared(parameters, omitting: omitted).filter { $0.untyped == nil }
    }

    private static func asked(_ parameters: [OpenAPI.Parameter]) -> [OpenAPI.Parameter] {
        parameters.filter { !ignoredHeaders.contains($0.name.lowercased()) }
    }

    private static func declared(_ parameters: [OpenAPI.Parameter], omitting omitted: [String]) -> [OpenAPI.Parameter] {
        let omitted = Set(omitted.map { $0.lowercased() })
        return parameters.filter { $0.place == .header && !omitted.contains($0.name.lowercased()) }
    }

    private static func isStated(_ name: String, by response: OpenAPI.Response) -> Bool {
        guard name.lowercased() == "content-type", let content = response.content else { return false }
        return content.contains { !$0.0.contains("*") && OpenAPI.Generator.Profile.Stream.Kind(media: $0.0) != .messages }
    }

    var streamed: Stream? { stream.stream }

    var key: String { Self.key(method, path.description + address.suffix) }

    var bare: String { Self.key(method, path) }

    var demands: Demands {
        var asked = parameters.count { $0.required == true && ($0.place == .header || $0.place == .query) }
        if address.header != nil { asked += 1 }
        if case .raw(let raw) = reply, raw.accept != nil { asked += 1 }
        return Demands(fixed: address.query.count, asked: asked)
    }

    static func key(_ method: OpenAPI.Method, _ path: some CustomStringConvertible) -> String {
        "\(method.rawValue.uppercased()) \(path)"
    }

    var variables: [String] {
        words.compactMap { word in
            guard case .parameter(let name) = word else { return nil }
            return name
        }
    }
}

extension OpenAPI.Generator.Route {

    init(
        _ operation: OpenAPI.Operation,
        _ method: OpenAPI.Method,
        _ path: OpenAPI.Path,
        _ address: OpenAPI.Generator.Address,
        _ words: [Word],
        _ item: OpenAPI.Item,
        _ below: OpenAPI.Generator.Tree.Below,
        _ profile: OpenAPI.Generator.Profile,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) {
        let hasParameter = below.hasParameter(words)
        let isNamed = operation.identifier.map(address.tells) ?? false
        let acts = OpenAPI.Generator.Tree.acting.contains(method)
        let isAction =
            profile.spelling.acts(path.segments.last { !$0.parts.isEmpty })
            || acts && !isNamed && !address.isMarked
                && (Self.isAction(words, item, hasParameter: hasParameter)
                    || profile.spelling.splits(path.segments.last { !$0.parts.isEmpty }) && Self.acting(item).count == 1)
        let holds =
            isAction && (below.hasAny(words) || OpenAPI.Generator.Tree.describing.contains { item.operations[$0] != nil })
        let key = Self.key(method, path.description + address.suffix)
        let parameters = try Self.parameters(operation, item, schemas.document).filter { !address.fixes($0) }
        let body = try operation.body.map { body throws(OpenAPI.Error) in try schemas.document.resolve(body, in: \.bodies) }
        let contents = method == .head ? [] : try Self.successes(operation, schemas.document).compactMap(\.response.content).filter { !$0.isEmpty }
        let stream = try Stream.find(profile.streams[key], in: contents, parameters, body?.content ?? [:], &schemas)
        let streamed = stream.stream
        let statuses = try Self.statuses(operation, method, schemas.document, streams: streamed != nil)
        let reply = Self.reply(statuses)
        let literals = words.compactMap(\.literal)
        let lists = try Self.lists(operation, reply, &schemas)
        let name: String
        if let given = profile.operations[key] {
            name = given
        } else if isNamed || address.isMarked, let identifier = operation.identifier {
            name = OpenAPI.Generator.Name(identifier).property
        } else if isAction, let action = literals.last {
            name = holds ? "callAsFunction" : OpenAPI.Generator.Name(action).property
        } else if method == .post,
            try Self.updates(words, item, hasParameter: hasParameter, hasChange: below.hasChange, &schemas)
        {
            name = "update"
        } else {
            name = Self.name(method, lists: lists)
        }
        let told = profile.operations[key] == nil
        let isMarkedByName = address.mark != nil && operation.identifier != nil
        let word = told && !isNamed && !isMarkedByName && name != "callAsFunction" ? OpenAPI.Generator.Address.word(address.query) : ""
        let mayBeList = told && name == "get" && operation.extensions["x-lists"] == nil
        let isDoubtful = mayBeList ? try Self.wraps(reply, &schemas) : false
        let argument = try Self.argument(operation, at: path)
        let server = argument == nil ? (operation.servers ?? item.servers)?.first : nil
        let origin = server?.origin
        let required = Self.headers(parameters, omitting: profile.omitted).filter { $0.required == true }.map(\.name)
        let mark = streamed?.mark.flatMap { $0.isQuery ? $0 : nil }
        let steps = Self.place(words, profile)
        let replied = try Self.replied(operation, schemas.document)
        self.init(
            method: method,
            path: path,
            address: address,
            argument: argument,
            fixed: parameters.compactMap(Self.fixed) + [mark?.fixedWhole].compactMap(\.self),
            base: argument == nil ? (operation.servers ?? item.servers ?? schemas.document.servers)?.first?.base ?? OpenAPI.Path([]) : OpenAPI.Path([]),
            origin: origin == schemas.document.servers?.first?.origin ? nil : origin,
            prefix: server?.prefix(before: schemas.document.servers?.first, knowing: required),
            host: server?.prefix(before: schemas.document.servers?.first, knowing: required) == nil
                ? server?.moved(from: schemas.document.servers?.first, knowing: required) : nil,
            signing: server?.extensions["x-signing-name"]?.string,
            words: words,
            place: isAction && !holds ? steps.dropLast() : steps,
            name: name + word,
            isAction: isAction && !holds,
            parameters: parameters.filter { Self.fixed($0) == nil && !($0.place == .query && $0.name == mark?.name) },
            body: body?.content ?? [:],
            requiresBody: body?.required == true,
            marks: try Self.marks(address, body, &schemas),
            reply: reply,
            versioned: try Self.versioned(operation, schemas.document, accepting: profile.accepts),
            statuses: statuses,
            versions: try Self.versions(operation, method, schemas.document, streams: streamed != nil),
            headers: Self.kept(replied, omitting: profile.omitted),
            untyped: Self.declared(Self.asked(parameters), omitting: profile.omitted).compactMap { header in
                header.untyped.map { .header(header.name, media: $0) }
            }
                + Self.declared(replied, omitting: profile.omitted).compactMap { header in
                    header.untyped.map { .replied(header.name, media: $0) }
                },
            lists: lists,
            isDoubtful: isDoubtful,
            stream: stream,
            refusesSuccess: operation.extensions["x-refused-success"]?.bool == true,
            isDeprecated: operation.deprecated == true,
            deprecation: operation.extensions["x-deprecated"]?.string,
            soap: operation.extensions["x-soap"].flatMap(Soap.init)
        )
    }

    private static func argument(_ operation: OpenAPI.Operation, at path: OpenAPI.Path) throws(OpenAPI.Error) -> String? {
        guard let value = operation.extensions["x-address"] else { return nil }
        guard let name = value.string, OpenAPI.Generator.Name.isProperty(OpenAPI.Generator.Name(name).property) else {
            throw .unexpected(value, at: JSON_Schema.Location(["paths", path.description, "x-address"]))
        }
        return name
    }

    private static func marks(
        _ address: OpenAPI.Generator.Address,
        _ body: OpenAPI.Body?,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> [(name: String, value: String)] {
        guard !address.query.isEmpty, let schema = body?.content.first(where: { $0.0.contains("urlencoded") })?.1.schema else { return [] }
        let constants = try schemas.constants(schema)
        return address.query.filter { constants[$0.name]?.string == $0.value }
    }

    static func fixed(_ parameter: OpenAPI.Parameter) -> (name: String, value: String)? {
        guard parameter.place == .query, parameter.required == true,
            let value = parameter.schema?.value["const"]?.string
        else { return nil }
        return (parameter.name, value)
    }

    static func entry(_ words: some Swift::Sequence<Word>, _ profile: OpenAPI.Generator.Profile) -> String {
        let written = words.map(\.description)
        let isOutside = profile.outside.contains { written.starts(with: $0.segments.map(\.description)) }
        return ((isOutside ? [] : profile.root.segments.map(\.description)) + written).map { "/" + $0 }.joined()
    }

    private static func place(_ words: [Word], _ profile: OpenAPI.Generator.Profile) -> [String] {
        var above: [Word] = []
        return words.compactMap { word in
            above.append(word)
            return word.literal.map { profile.steps[entry(above, profile)] ?? member($0, of: profile.namespace) }
        }
    }

    private static func member(_ word: String, of namespace: String) -> String {
        let name = OpenAPI.Generator.Name(word)
        let hides = namespace.split(separator: ".").first.map(String.init) == name.type
        return hides || OpenAPI.Generator.Name.Clash.areas(besideRun: false).contains(name.property) ? "\(word) value" : word
    }

    mutating func yield(beside runs: Set<[String]>) {
        let clashes = OpenAPI.Generator.Name.Clash.areas(besideRun: true)
        var above: [String] = []
        place = place.map { word in
            defer { above.append(word) }
            return runs.contains(above) && clashes.contains(OpenAPI.Generator.Name(word).property) ? "\(word) value" : word
        }
    }

    private static func isAction(_ words: [Word], _ item: OpenAPI.Item, hasParameter: Bool) -> Bool {
        guard words.last?.literal != nil, let before = words.dropLast().last, before.literal == nil else { return false }
        return !hasParameter && acting(item) == [.post]
    }

    private static func acting(_ item: OpenAPI.Item) -> [OpenAPI.Method] {
        OpenAPI.Generator.Tree.acting.filter { item.operations[$0] != nil }
    }

    private static func updates(
        _ words: [Word],
        _ item: OpenAPI.Item,
        hasParameter: Bool,
        hasChange: Bool,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> Bool {
        if case .parameter? = words.last { return true }
        guard !hasParameter, !hasChange, let get = item.operations[.get] else { return false }
        return try !lists(get, reply(try statuses(get, .get, schemas.document)), &schemas)
    }

    private static func name(_ method: OpenAPI.Method, lists: Bool) -> String {
        switch method {
        case .get: lists ? "list" : "get"
        case .post: "create"
        case .put: "replace"
        case .patch: "update"
        case .delete, .options, .head, .trace, .query: method.rawValue
        }
    }

    private static func lists(
        _ operation: OpenAPI.Operation,
        _ reply: Reply,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> Bool {
        if let stated = operation.extensions["x-lists"]?.bool { return stated }
        guard let schema = reply.schema else { return false }
        return try schemas.lists(schema)
    }

    private static func wraps(_ reply: Reply, _ schemas: inout OpenAPI.Generator.Schemas) throws(OpenAPI.Error) -> Bool {
        guard let schema = reply.schema else { return false }
        return try schemas.wraps(schema)
    }

    private static func same(_ one: OpenAPI.Parameter, _ other: OpenAPI.Parameter) -> Bool {
        guard one.place == other.place else { return false }
        return one.place == .header ? one.name.lowercased() == other.name.lowercased() : one.name == other.name
    }

    static func parameters(
        _ operation: OpenAPI.Operation,
        _ item: OpenAPI.Item,
        _ document: OpenAPI.Document
    ) throws(OpenAPI.Error) -> [OpenAPI.Parameter] {
        var parameters: [OpenAPI.Parameter] = []
        for component in (item.parameters ?? []) + (operation.parameters ?? []) {
            let parameter = try document.resolve(component, in: \.parameters)
            if let index = parameters.firstIndex(where: { same($0, parameter) }) {
                parameters[index] = parameter
            } else {
                parameters.append(parameter)
            }
        }
        return parameters
    }

    private static let ordinary: Set<String> = ["200", "201", "202", "203", Status.any]

    static func reply(_ statuses: [Status]) -> Reply {
        (statuses.first { ordinary.contains($0.code) } ?? statuses.first)?.reply ?? .none
    }

    private static func versioned(
        _ operation: OpenAPI.Operation,
        _ document: OpenAPI.Document,
        accepting also: String?
    ) throws(OpenAPI.Error) -> String? {
        for (_, response) in try successes(operation, document) {
            guard let type = response.content?.lazy.map(\.name).first(where: { $0.contains("json") }) else { continue }
            let essence = type.prefix { $0 != ";" }
            guard let also else { return essence.contains("/vnd.") ? String(essence) : nil }
            guard essence.contains("."), essence.hasSuffix("+json") else { return nil }
            return "\(essence), \(also)"
        }
        return nil
    }

    private static func versions(
        _ operation: OpenAPI.Operation,
        _ method: OpenAPI.Method,
        _ document: OpenAPI.Document,
        streams: Bool
    ) throws(OpenAPI.Error) -> [Version] {
        guard method != .head else { return [] }
        let successes = try successes(operation, document)
        let offered = successes.map { offers($0.response.content ?? [:], streams: streams) }
        var types: [String] = []
        var differing: Set<String> = []
        for offers in offered {
            guard let kept = offers.first else { continue }
            for offer in offers.dropFirst() where offer.essence != kept.essence {
                if !types.contains(offer.essence) { types.append(offer.essence) }
                if offer.media.schema != kept.media.schema { differing.insert(offer.essence) }
            }
        }
        return try types.map { type throws(OpenAPI.Error) in
            var statuses: [Status] = []
            for (success, offers) in zip(successes, offered) {
                var content = success.response.content ?? [:]
                if let offer = offers.first(where: { $0.essence == type }) { content = [offer.name: offer.media] }
                statuses.append(Status(code: success.code, reply: try reply(content, document, streams: streams)))
            }
            return Version(type: type, differs: differing.contains(type), statuses: statuses)
        }
    }

    private static func offers(
        _ content: OpenAPI.Map<OpenAPI.Media>,
        streams: Bool
    ) -> [(name: String, essence: String, media: OpenAPI.Media)] {
        content.compactMap { name, media in
            guard OpenAPI.Generator.Body.Content(name) == .json,
                !streams || OpenAPI.Generator.Profile.Stream.Kind(media: name) == nil
            else { return nil }
            return (name, OpenAPI.Generator.Raw.essence(name), media)
        }
    }

    private static func successes(
        _ operation: OpenAPI.Operation,
        _ document: OpenAPI.Document
    ) throws(OpenAPI.Error) -> [(code: String, response: OpenAPI.Response)] {
        guard let statuses = operation.responses?.statuses else { return [] }
        var successes: [(code: String, response: OpenAPI.Response)] = []
        let coded = statuses.filter { $0.name.count == 3 }.sorted { $0.name < $1.name }
        let isRedirected = !coded.contains { $0.name.hasPrefix("2") }
        for (code, component) in coded where code.hasPrefix("2") || Status.redirects(code) {
            let response = try document.resolve(component, in: \.responses)
            guard isRedirected || code.hasPrefix("2") || response.extensions["x-success"]?.bool == true else { continue }
            successes.append((code, response))
        }
        return successes
    }

    private static func statuses(
        _ operation: OpenAPI.Operation,
        _ method: OpenAPI.Method,
        _ document: OpenAPI.Document,
        streams: Bool = false
    ) throws(OpenAPI.Error) -> [Status] {
        try successes(operation, document).map { success throws(OpenAPI.Error) in
            let reply = method == .head ? Reply.none : try reply(success.response.content ?? [:], document, streams: streams)
            return Status(code: success.code, reply: reply)
        }
    }

    static func replied(
        _ operation: OpenAPI.Operation,
        _ document: OpenAPI.Document
    ) throws(OpenAPI.Error) -> [OpenAPI.Parameter] {
        let successes = try successes(operation, document)
        var headers: [OpenAPI.Parameter] = []
        for (_, response) in successes {
            for (name, component) in response.headers ?? [:]
            where !isStated(name, by: response) && !headers.contains(where: { $0.name.lowercased() == name.lowercased() }) {
                let header = try document.resolve(component, in: \.headers)
                let isAlways = successes.allSatisfy { $0.response.headers?[name] != nil }
                headers.append(
                    OpenAPI.Parameter(
                        name: name,
                        place: .header,
                        required: isAlways && header.required == true,
                        schema: header.schema,
                        content: header.content
                    )
                )
            }
        }
        return headers
    }

    private static func reply(
        _ content: OpenAPI.Map<OpenAPI.Media>,
        _ document: OpenAPI.Document,
        streams: Bool
    ) throws(OpenAPI.Error) -> Reply {
        let content = content.filter { !streams || OpenAPI.Generator.Profile.Stream.Kind(media: $0.name) == nil }
        for (type, media) in content where type.contains("json") {
            return .value(media.schema ?? .object(JSON_Schema.Object()))
        }
        for (type, media) in content {
            let format = try media.schema.flatMap { schema throws(OpenAPI.Error) in
                var schemas = OpenAPI.Generator.Schemas(document)
                return try schemas.shape(schema).format
            }
            if OpenAPI.Generator.Raw.isXML(type), format != "binary", let schema = media.schema {
                var schemas = OpenAPI.Generator.Schemas(document)
                return try schemas.root(schema).map { .markup(schema, root: $0) } ?? .other(type)
            }
            return OpenAPI.Generator.Raw(reply: type, format: format).map(Reply.raw) ?? .other(type)
        }
        return .none
    }
}
