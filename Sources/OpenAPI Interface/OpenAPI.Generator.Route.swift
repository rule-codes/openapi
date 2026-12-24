extension OpenAPI.Generator {

    struct Route {

        let method: OpenAPI.Method

        let path: OpenAPI.Path

        let words: [Word]

        let place: [String]

        let name: String

        let isAction: Bool

        let parameters: [OpenAPI.Parameter]

        let body: OpenAPI.Map<OpenAPI.Media>

        let reply: Reply

        let lists: Bool
    }
}

extension OpenAPI.Generator.Route {

    var key: String { "\(method.rawValue.uppercased()) \(path)" }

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
        _ words: [Word],
        _ item: OpenAPI.Item,
        _ below: OpenAPI.Generator.Tree.Below,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) {
        let isAction = Self.isAction(words, item, hasParameter: below.hasParameter(path))
        let holds = isAction && below.hasAny(path)
        let reply = try Self.reply(operation, schemas.document)
        let literals = words.compactMap(\.literal)
        let lists = try Self.lists(reply, &schemas)
        let name: String
        if isAction {
            name = holds ? "callAsFunction" : OpenAPI.Generator.Name(literals.last ?? "").property
        } else if method == .post,
            try Self.updates(words, item, hasParameter: below.hasParameter(path), hasChange: below.hasChange, &schemas)
        {
            name = "update"
        } else {
            name = Self.name(method, lists: lists)
        }
        self.init(
            method: method,
            path: path,
            words: words,
            place: isAction && !holds ? literals.dropLast() : literals,
            name: name,
            isAction: isAction,
            parameters: try Self.parameters(operation, item, schemas.document),
            body: try operation.body.map { body throws(OpenAPI.Error) in
                try schemas.document.resolve(body, in: \.bodies).content
            } ?? [:],
            reply: reply,
            lists: lists
        )
    }

    private static func isAction(_ words: [Word], _ item: OpenAPI.Item, hasParameter: Bool) -> Bool {
        guard words.count > 1, words[words.count - 1].literal != nil, words[words.count - 2].literal == nil else { return false }
        return !hasParameter && OpenAPI.Generator.Tree.methods.filter { item.operations[$0] != nil } == [.post]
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
        return try !lists(try reply(get, schemas.document), &schemas)
    }

    private static func name(_ method: OpenAPI.Method, lists: Bool) -> String {
        switch method {
        case .get: lists ? "list" : "get"
        case .post: "create"
        case .put: "replace"
        case .patch: "update"
        case .delete, .options, .head, .trace: method.rawValue
        }
    }

    private static func lists(
        _ reply: Reply,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) -> Bool {
        guard case .value(let schema) = reply else { return false }
        return try schemas.lists(schema)
    }

    private static func parameters(
        _ operation: OpenAPI.Operation,
        _ item: OpenAPI.Item,
        _ document: OpenAPI.Document
    ) throws(OpenAPI.Error) -> [OpenAPI.Parameter] {
        var parameters: [OpenAPI.Parameter] = []
        for component in (item.parameters ?? []) + (operation.parameters ?? []) {
            let parameter = try document.resolve(component, in: \.parameters)
            if let index = parameters.firstIndex(where: { $0.name == parameter.name && $0.place == parameter.place }) {
                parameters[index] = parameter
            } else {
                parameters.append(parameter)
            }
        }
        return parameters
    }

    private static func reply(
        _ operation: OpenAPI.Operation,
        _ document: OpenAPI.Document
    ) throws(OpenAPI.Error) -> Reply {
        guard let statuses = operation.responses?.statuses else { return .none }
        for status in ["200", "201", "202", "203", "2XX"] {
            guard let component = statuses[status] else { continue }
            let content = try document.resolve(component, in: \.responses).content ?? [:]
            for (type, media) in content where type.contains("json") {
                return .value(media.schema ?? .object(JSON_Schema.Object()))
            }
            if let type = content.names.first { return .other(type) }
        }
        return .none
    }
}
