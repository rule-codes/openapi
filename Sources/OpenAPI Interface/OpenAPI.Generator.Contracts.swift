extension OpenAPI.Generator {

    struct Contracts {

        let profile: Profile

        private(set) var files: OpenAPI.Map<String> = [:]

        private(set) var calls: [Call] = []

        private(set) var addressed: OpenAPI.Map<String> = [:]

        private(set) var marked: OpenAPI.Map<String> = [:]

        private(set) var gaps: [Gap] = []

        private(set) var refusals: [Refusal] = []

        private(set) var roots: [OpenAPI.Generator.Types.Root] = []

        private(set) var coding: Set<String> = []

        private var kinds: [String: String] = [:]

        private var unions: [String: (name: String, schema: JSON_Schema)] = [:]

        private(set) var requests: OpenAPI.Map<String> = [:]

        private(set) var offers = Offers()

        private var shadows = Shadows()

        init(_ profile: Profile) {
            self.profile = profile
        }
    }
}

extension OpenAPI.Generator.Contracts {

    typealias Name = OpenAPI.Generator.Name
    typealias Tree = OpenAPI.Generator.Tree
    typealias Route = OpenAPI.Generator.Route
    typealias Shadows = OpenAPI.Generator.Shadows
    typealias Types = OpenAPI.Generator.Types
    typealias Body = OpenAPI.Generator.Body

    private struct Draft {
        let route: Route
        var name: String
        let labels: [String]
        let query: OpenAPI.Generator.Shape?
        let headers: [OpenAPI.Parameter]
        let body: Body
        var streamed: String?
    }

    fileprivate struct Written {
        var requirements: [String] = []
        var ended: [String] = []
        var calls: [String] = []
        var routes: [String] = []
        var requests: [String] = []
        var replies: [String] = []
        var offers: [OpenAPI.Generator.Offer] = []
        var coded: [String] = []
        var codes = false
        var request = "Request"
        var reply = "Reply"
        var symbols: Set<String> = []
    }

    mutating func write(with types: inout Types) throws(OpenAPI.Error) {
        let tree = try Tree(profile, &types.schemas, gaps: &gaps)
        shadows = Shadows(tree, profile)
        try agree(tree, &types)
        for (place, union) in unions.sorted(by: { $0.key < $1.key }) where kinds[place] == Self.union {
            kinds[place] = try types.scalar(union.schema, of: union.name)
        }
        kinds = kinds.filter { $0.value != Self.text }
        guard !tree.routes.isEmpty || !tree.words.isEmpty else { return }
        try write(tree, at: [], &types)
    }

    private mutating func agree(_ tree: Tree, _ types: inout Types) throws(OpenAPI.Error) {
        for word in tree.words {
            if let child = tree.children[word] { try agree(child, &types) }
        }
        for route in tree.routes {
            for name in route.variables {
                let place = Self.place(of: name, in: route)
                var type = try type(of: name, in: route, &types)
                if let schema = try union(of: name, in: route, &types) {
                    let first = unions[place] ?? (name, schema)
                    unions[place] = first
                    if first.schema == schema { type = Self.union }
                }
                kinds[place] = Self.agreed(kinds[place] ?? type, type)
            }
        }
    }

    private static let union = "union"

    private static let text = "String"

    private func union(of name: String, in route: Route, _ types: inout Types) throws(OpenAPI.Error) -> JSON_Schema? {
        guard isWhole(name, in: route), let schema = route.parameters.first(where: { $0.place == .path && $0.name == name })?.schema else { return nil }
        return try types.isScalar(schema) ? schema : nil
    }

    private static func agreed(_ one: String, _ other: String) -> String {
        guard one != other else { return one }
        let unsigned: Set<String> = ["UInt", "UInt64"]
        let integers = unsigned.union(["Int32", "Int64", "UInt32"])
        guard integers.contains(one), integers.contains(other) else { return text }
        return unsigned.contains(one) || unsigned.contains(other) ? "UInt64" : "Int64"
    }

    private static func place(of name: String, in route: Route) -> String {
        let above = route.words.prefix { $0 != .parameter(name) }
        return (above + [.parameter(name)]).map(\.description).joined(separator: "/")
    }

    private func type(of name: String, in route: Route, _ types: inout Types) throws(OpenAPI.Error) -> String {
        let parameter = route.parameters.first { $0.place == .path && $0.name == name }
        let shape = try parameter?.schema.map { schema throws(OpenAPI.Error) in try types.schemas.shape(schema) }
        return isWhole(name, in: route) ? shape?.stated?.type ?? Self.scalar(shape) : Self.scalar(shape)
    }

    private mutating func write(_ tree: Tree, at place: [String], _ types: inout Types) throws(OpenAPI.Error) {
        for word in tree.words {
            if let child = tree.children[word] { try write(child, at: place + [word], &types) }
        }
        let names = ["API"] + place.map { Name($0).type }
        let full = ([profile.namespace] + names).joined(separator: ".")
        var written = Written()
        let childTypes = Set(tree.words.map { Name($0).type })
        written.requirements = tree.words.map { word in
            "var \(Name.escaped(Name(word).property)): \(full).\(Name(word).type) { get }"
        }
        let drafts = try drafts(tree, &types)
        let aliased = drafts.contains { $0.name == "callAsFunction" } ? childTypes.union(["Request"]) : childTypes
        let named = drafts.map { (name: $0.name, labels: $0.labels) } + drafts.compactMap { draft in draft.streamed.map { (name: $0, labels: draft.labels) } }
        let symbols = Set(named.map { Self.symbol($0.name, $0.labels, among: named) })
        written.symbols = symbols
        written.reply = Name.Free(reserved: childTypes.union(symbols), word: "Values")(written.reply)
        written.request = Name.Free(reserved: aliased.union(symbols), word: "Values")(written.request)
        for draft in drafts {
            let symbol = Self.symbol(draft.name, draft.labels, among: named)
            let streamed = draft.streamed.map { Self.symbol($0, draft.labels, among: named) }
            try write(draft, symbol, streamed, in: full, &types, &written)
        }
        let holder = ([profile.namespace] + names.dropLast()).joined(separator: ".")
        let name = place.last.map { Name($0).type } ?? "API"
        var text = """
            extension \(holder) {
                @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
                public struct \(name): \(OpenAPI.Generator.Scope.qualifies(name) ? full : name).Interface, Sendable {
                    public protocol Interface {
            \((written.requirements + written.ended + written.calls).map { "            \($0)\n" }.joined())        }
                }
            }

            extension \(full): HTTP.Interface {}

            """
        text += written.routes.map { "\n" + $0 }.joined()
        text += Self.space(written.request, in: full, written.requests)
        text += Self.space(written.reply, in: full, written.replies)
        if profile.arguments {
            text += offers.add(written.offers, replies: written.coded, of: names.joined(separator: "."), full, children: tree.words)
        }
        files[names.joined(separator: ".")] = text + types.drain()
        if !written.requests.isEmpty { requests[names.joined(separator: ".")] = written.request }
        if written.codes { coding.insert(names.joined(separator: ".")) }
    }

    private static func space(_ name: String, in full: String, _ types: [String]) -> String {
        guard !types.isEmpty else { return "" }
        let members = types.map { "\nextension \(full).\(name) {\n\($0)}\n" }
        return """

            extension \(full) {
                public enum \(name) {}
            }

            """ + members.joined()
    }
}

extension OpenAPI.Generator.Contracts {

    private mutating func drafts(_ tree: Tree, _ types: inout Types) throws(OpenAPI.Error) -> [Draft] {
        let children = Set(tree.words.map { Name($0).property })
        let clashes = Name.Clash.calls(besideRun: tree.routes.contains { $0.name == "callAsFunction" })
        var drafts: [Draft] = []
        for route in tree.routes {
            let query = Self.query(route)
            var body = try Body(route, &types.schemas)
            if let mark = route.streamed?.mark, !mark.isQuery {
                if let shape = body.shape { types.hold(mark.name, of: shape) }
                body.remove(mark.name)
            }
            var labels = route.variables.map { Name($0).property }
            if query != nil { labels.append("query") }
            let headers = Route.headers(route.parameters, omitting: profile.omitted)
            if !headers.isEmpty { labels.append("headers") }
            if body.isModelled { labels.append("request") }
            if let argument = route.argument {
                let label = Name(argument).property
                let isAddressOnly = route.variables.isEmpty && query == nil && route.fixed.isEmpty
                if !isAddressOnly || labels.contains(label) { refusals.append(.init(kind: .operation, entry: route.key, reason: .addressed)) }
                labels.insert(label, at: 0)
            }
            let isGiven = profile.operations[route.key] != nil
            let isReserved = clashes.contains(route.name)
            var name = isReserved ? route.name + "Value" : route.name
            let isTaken = children.contains(name) || drafts.contains { $0.name == name && $0.labels == labels }
            if isGiven, isTaken || isReserved || !Name.isProperty(name) {
                let holder = Self.holder(of: name, labels, among: children, drafts)
                refusals.append(.init(kind: .operation, entry: route.key, reason: isTaken || isReserved ? .taken : .invalid, holder: holder))
            } else if isTaken {
                name += Name(route.variables.last ?? route.words.last?.name ?? "").type
            }
            gaps += route.untyped.map { .init(operation: route.key, kind: $0) }
            var draft = Draft(route: route, name: name, labels: labels, query: query, headers: headers, body: body)
            switch route.stream {
            case .none: break
            case .untyped(let media): gaps.append(.init(operation: route.key, kind: .stream(media)))
            case .refused(let reason): refusals.append(.init(kind: .stream, entry: route.key, reason: reason))
            case .stream(let stream) where stream.isAlone: break

            case .stream:
                let entry = route.key + Route.Stream.ending
                let given = profile.operations[entry]
                var streamed = given ?? Route.Stream.name(name)
                let isTaken = { (name: String) in children.contains(name) || drafts.contains { $0.name == name && $0.labels == labels } }
                if given != nil, isTaken(streamed) || clashes.contains(streamed) || !Name.isProperty(streamed) {
                    let holder = Self.holder(of: streamed, labels, among: children, drafts)
                    refusals.append(.init(kind: .operation, entry: entry, reason: Name.isProperty(streamed) ? .taken : .invalid, holder: holder))
                }
                let same = drafts.filter { $0.labels == labels }.map(\.name)
                streamed = Name.Free(reserved: children.union(same))(streamed)
                draft.streamed = streamed
            }
            drafts.append(draft)
        }
        return drafts
    }

    private static func holder(of name: String, _ labels: [String], among words: Set<String>, _ drafts: [Draft]) -> String? {
        if let draft = drafts.first(where: { $0.name == name && $0.labels == labels }) { return draft.route.key }
        return words.contains(name) ? "the path word \(name)" : nil
    }

    private static func symbol(_ name: String, _ labels: [String], among names: [(name: String, labels: [String])]) -> String {
        let same = names.filter { $0.name == name }
        var alike = same.map { ArraySlice($0.labels) }
        var symbol = Name.capitalized(name)
        for label in labels where alike.count > 1 {
            alike = alike.compactMap { $0.first == label ? $0.dropFirst() : nil }
            symbol += Name.capitalized(label)
        }
        return symbol
    }

    private static func operation(_ name: String, _ symbol: String) -> String {
        guard name == "callAsFunction" else { return symbol == "Init" ? "`init`" : symbol }
        let variant = symbol.dropFirst(Name.capitalized(name).count)
        return variant.isEmpty ? "Run" : "\(variant)"
    }

    private static func query(_ route: Route) -> OpenAPI.Generator.Shape? {
        var shape = OpenAPI.Generator.Shape(kinds: [.object])
        for parameter in route.parameters where parameter.place == .query {
            shape.properties[parameter.name] = parameter.schema ?? parameter.json ?? .object(JSON_Schema.Object([.type(.one(.string))]))
            if parameter.required == true { shape.required.append(parameter.name) }
        }
        return shape.properties.isEmpty ? nil : shape
    }

    private func minimums(_ fields: [Types.Field], of route: Route, _ types: inout Types) throws(OpenAPI.Error) -> String {
        var written = ""
        let acts = Self.removes(route)
        let queries = Dictionary(
            route.parameters.lazy.filter { $0.place == .query }.map { ($0.name, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        for field in fields {
            let joined = field.type.hasPrefix("\(profile.namespace).Joined<")
            let wrapped = field.type.hasPrefix("JSON.Text<")
            let type = wrapped ? field.type.dropFirst("JSON.Text<".count) : field.type[...]
            guard joined || type.hasPrefix("[") && !type.hasPrefix("[String: ") else { continue }
            let parameter = queries[field.key]
            let schema = parameter?.schema ?? parameter?.json
            var stated: Int?
            if let schema { stated = try types.schemas.minimumItems(schema) }
            let least = max(stated ?? 0, acts ? 1 : 0)
            guard least > 0 else { continue }
            let list = "$0.\(Name.escaped(field.name))\(field.optional ? "?" : "")\(joined ? ".elements" : wrapped ? ".value" : "").count"
            written += ".minimum(\(least), \(Name.literal(field.key))) { \(list) }"
        }
        return written
    }

    private static func removes(_ route: Route) -> Bool {
        guard route.method != .delete else { return true }
        guard route.method != .get else { return false }
        let text = "\(route.key) \(route.name)".lowercased()
        return ["cancel", "delete", "destroy", "purge", "remove", "revoke", "terminate"].contains { text.contains($0) }
    }

    private func isWhole(_ variable: String, in route: Route) -> Bool {
        let parameter = route.parameters.first { $0.place == .path && $0.name == variable }
        guard !profile.addresses.contains(variable), !profile.reserved.contains(variable), parameter?.holdsSlashes != true else { return false }
        return route.path.segments.contains { segment in
            guard segment.parts.count == 1, case .parameter(variable)? = segment.parts.first else { return false }
            return true
        }
    }

    private static func scalar(_ shape: OpenAPI.Generator.Shape?) -> String {
        guard let shape else { return text }
        return switch shape.kind {
        case .integer: shape.integer
        case .number: shape.decimal?.type ?? "Double"
        case .boolean: "Bool"
        default: text
        }
    }
}

extension OpenAPI.Generator.Contracts {

    private mutating func write(
        _ draft: Draft,
        _ symbol: String,
        _ streamed: String?,
        in full: String,
        _ types: inout Types,
        _ written: inout Written
    ) throws(OpenAPI.Error) {
        let route = draft.route
        var parameters: [OpenAPI.Generator.Call.Parameter] = []
        for name in route.variables {
            let type = kinds[Self.place(of: name, in: route)] ?? Self.text
            parameters.append(.init(label: Name.escaped(Name(name).property), type: type))
        }
        if let argument = route.argument {
            parameters.append(.init(label: Name.escaped(Name(argument).property), type: "IETF.RFC.`3986`.URI"))
        }
        var inputs: [OpenAPI.Generator.Call.Input] = []
        var parts: [String] = []
        if let query = draft.query {
            let name = written.name("Query", of: symbol, isAlone: !draft.body.isRecord)
            let asked = route.parameters.filter { $0.place == .query }
            let joined = Set(asked.lazy.filter { $0.explode == false && ($0.style ?? .form) == .form }.map(\.name))
            let record = try types.record(
                name,
                query,
                in: "\(full).\(written.request)",
                OpenAPI.Generator.Encoding(asked.map(\.style)),
                joined: joined,
                json: asked.reduce(into: [:]) { if $1.json != nil { $0[$1.name] = "JSON.Text" } }
            )
            written.requests.append(record.text)
            let type = "\(full).\(written.request).\(name)"
            inputs.append(.init(label: "query", type: type, fields: record.parameters))
            let minimums = try minimums(record.fields, of: route, &types)
            parts.append("HTTP.Query.form(\(type).self)\(minimums)")
        }
        if !draft.headers.isEmpty {
            let name = written.name("Headers", of: symbol, isAlone: !draft.body.isRecord)
            let record = try types.headers(name, draft.headers, in: "\(full).\(written.request)")
            written.requests.append(record.text)
            let type = "\(full).\(written.request).\(name)"
            inputs.append(.init(label: "headers", type: type, fields: record.parameters))
            parts.append("HTTP.Header.record(\(type).self)")
        }
        switch draft.body {
        case .none:
            break

        case .media:
            inputs.append(.init(label: "request", type: "HTTP.Body.Media", fields: nil))
            parts.append("HTTP.Body.Media.Coder()")

        case .other(let media):
            gaps.append(.init(operation: route.key, kind: .body(media)))

        case .record(let shape, let encoding, let media):
            let json = try OpenAPI.Generator.Body.texts(of: shape, route.body[media], encoding, in: types.space, &types.schemas)
            let stated = encoding.isForm ? route.body[media]?.encoding ?? [:] : [:]
            let joined = Set(stated.lazy.filter { $0.1.explode == false && ($0.1.style ?? .form) == .form }.map(\.0))
            let record = try types.record(symbol, shape, in: "\(full).\(written.request)", encoding, joined: joined, json: json)
            written.requests.append(record.text)
            let type = "\(full).\(written.request).\(symbol)"
            inputs.append(.init(label: "request", type: type, fields: record.parameters))
            parts.append(encoding.isForm ? "HTTP.Body.form(\(type).self)" : Self.json(type, as: media))

        case .upload(let shape, let files, let encoding, let json):
            let record = try types.upload(symbol, shape, files: files, in: "\(full).\(written.request)", encoding, json: json)
            written.requests.append(record.text)
            let type = "\(full).\(written.request).\(symbol)"
            inputs.append(.init(label: "request", type: type, fields: record.parameters))
            parts.append("HTTP.Body.multipart(\(type).self)")

        case .query(let shape):
            let record = try types.record(symbol, shape, in: "\(full).\(written.request)", .query)
            for schema in route.body.compactMap(\.element.schema) {
                let shape = try types.schemas.shape(schema)
                for mark in route.marks { types.hold(mark.name, of: shape) }
            }
            written.requests.append(record.text)
            let type = "\(full).\(written.request).\(symbol)"
            inputs.append(.init(label: "request", type: type, fields: record.parameters))
            let marks = route.marks.map { "\(Name.literal($0.name)): \(Name.literal($0.value))" }.joined(separator: ", ")
            parts.append("HTTP.Body.form(\(type).self, in: .dotted, marks: [\(marks.isEmpty ? ":" : marks)])")

        case .markup(let schema, let root, let media, let isRequired):
            var used: Set<String> = []
            let holder = "\(full).\(written.request)"
            let shape = try types.schemas.shape(schema)
            let type: String
            let isClosed = shape.kind == .object && shape.additional == .boolean(false)
            if isRequired, !shape.properties.isEmpty || isClosed {
                let record = try types.record(symbol, shape, in: holder, .xml)
                written.requests.append(record.text)
                type = "\(holder).\(symbol)"
                inputs.append(.init(label: "request", type: type, fields: record.parameters))
            } else {
                type = try types.type(schema, named: isRequired ? "\(symbol) body" : symbol, in: holder, .xml, &written.requests, &used)
                inputs.append(.init(label: "request", type: isRequired ? type : type + "?", fields: nil))
            }
            let stated = Self.names(media).map { $0 == ("application", "xml") ? "" : ", type: \(Name.literal($0.type)), subtype: \(Name.literal($0.subtype))" }
            let tag = try types.schemas.markup(schema).tag(root)
            let (coder, outermost) = try types.enveloped(schema, try types.coder(schema, type, .xml), as: tag)
            let coded = "HTTP.Body.Coded(HTTP.Body.XML(\(coder), as: \(outermost)\(stated ?? "")\(route.soap?.parameters ?? "")))"
            parts.append(isRequired ? coded : "HTTP.Body.Optional(\(coded))")

        case .raw(let raw):
            inputs.append(.init(label: "request", type: raw.type, fields: nil))
            parts.append(raw.body)

        case .related(let schema, _):
            var used: Set<String> = []
            let type = try types.type(schema, named: "\(symbol) body", in: "\(full).\(written.request)", .json, &written.requests, &used)
            inputs.append(.init(label: "request", type: "HTTP.Body.Multipart.Related<\(type)>", fields: nil))
            parts.append("HTTP.Body.related(HTTP.Body.JSON(\(type).coder))")

        case .value(let schema, let media):
            var used: Set<String> = []
            let encoding = try types.schemas.encoding(of: schema, as: media)
            let type = try types.type(schema, named: "\(symbol) body", in: "\(full).\(written.request)", encoding, &written.requests, &used)
            inputs.append(.init(label: "request", type: type, fields: nil))
            parts.append(Self.lines(type, as: media) ?? Self.json(type, as: media))
        }
        for (index, segment) in route.path.segments.enumerated() {
            guard case .parameter(let name)? = segment.parts.first, profile.addresses.contains(name) else { continue }
            if index != route.path.segments.indices.last || segment.parts.count > 1 || draft.query != nil {
                refusals.append(.init(kind: .address, entry: name, reason: .followed))
            }
        }
        root(draft)
        let failure = "\(profile.namespace).Failure"
        var requirements: [String] = []
        defer { if route.path.hasEnding { written.ended += requirements } else { written.calls += requirements } }
        func add(_ name: String, _ symbol: String, _ part: String?, _ answer: OpenAPI.Generator.Answer) {
            let stream = part == nil ? nil : route.streamed
            let call = OpenAPI.Generator.Call(
                route: route,
                name: name,
                parameters: parameters,
                inputs: inputs,
                answer: answer,
                stream: stream,
                given: stream.flatMap { _ in profile.operations[route.key + Route.Stream.ending] }
            )
            calls.append(call)
            requirements = ["func \(Name.escaped(name))(\(call.signature.joined(separator: ", "))) async throws(\(failure))\(answer.result)"] + requirements
            let operation = "\(full).\(Self.operation(name, symbol))"
            let parts = parts.map { route.streamed?.mark?.marked($0, streams: part != nil) ?? $0 }
            written.routes.append(self.route(call, operation, parts, part))
            if route.argument != nil || route.soap != nil {
                addressed[call.key] = operation
            } else if route.address.mark != nil {
                marked[call.key] = operation
            }
            written.offers.append(.init(call, of: operation, in: profile.namespace, body: draft.body, answer: answer))
        }
        if route.streamed?.isAlone != true { add(draft.name, symbol, nil, try answer(route, symbol, in: full, &types, &written)) }
        guard let stream = route.streamed else { return }
        let (name, streamSymbol) = (draft.streamed ?? draft.name, streamed ?? symbol)
        var used: Set<String> = []
        var headers: OpenAPI.Generator.Answer.Coded?
        if stream.isAlone, !route.headers.isEmpty {
            let holder = "\(full).\(written.reply)"
            let named = written.name("Headers", of: streamSymbol, isAlone: false)
            written.replies.append(try types.headers(named, route.headers, in: holder, .reply).text)
            headers = .headers("\(holder).\(named)")
        } else if stream.isAlone, route.statuses.count > 1 {
            headers = .nothing
        }
        let encoding = stream.isMarkup ? OpenAPI.Generator.Encoding.xml : .json
        var part = "[Byte]"
        if let schema = stream.schema {
            part = try types.type(schema, named: streamSymbol, in: "\(full).\(written.reply)", encoding, &written.replies, &used)
            if !stream.isMarkup, !part.hasPrefix("\(profile.namespace).") { written.codes = true }
        }
        add(name, streamSymbol, part, .stream(part, or: failure, after: headers))
    }

    private mutating func root(_ draft: Draft) {
        let route = draft.route
        var written: [(place: String, schema: JSON_Schema?)] = []
        for parameter in route.parameters where parameter.place == .query {
            written.append(("query.\(parameter.name)", parameter.schema ?? parameter.json))
        }
        switch draft.body {
        case .record(_, _, let media), .value(_, let media): written.append(("request", route.body[media]?.schema))
        case .related(let schema, _), .markup(let schema, _, _, _): written.append(("request", schema))
        case .query: written.append(("request", route.body.first { $0.0.contains("urlencoded") }?.1.schema))

        case .upload:
            let multipart = route.body.first { $0.0.hasPrefix("multipart/form-data") }
            written.append(("request", multipart?.1.schema))

        case .none, .raw, .media, .other: break
        }
        for header in draft.headers { written.append(("header.\(header.name)", header.json)) }
        for header in route.headers { written.append(("reply header.\(header.name)", header.json)) }
        if let schema = route.reply.schema { written.append(("reply", schema)) }
        if let stream = route.streamed { written.append(("stream", stream.schema)) }
        for status in route.statuses where status.reply != route.reply {
            if let schema = status.reply.schema { written.append(("reply \(status.code)", schema)) }
        }
        for (place, schema) in written {
            guard let schema else { continue }
            roots.append(.init(operation: route.key, place: place, schema: schema))
        }
    }

    private static func json(_ type: String, as media: String) -> String {
        guard let name = names(media), name != ("application", "json") else {
            return "HTTP.Body.json(\(type).self)"
        }
        return "HTTP.Body.json(\(type).self, type: \(Name.literal(name.type)), subtype: \(Name.literal(name.subtype)))"
    }

    private static func lines(_ type: String, as media: String) -> String? {
        guard OpenAPI.Generator.Profile.Stream.Kind(media: media) == .lines, type.hasPrefix("["), !type.hasPrefix("[String: "),
            type.hasSuffix("]"), let name = names(media)
        else { return nil }
        let element = "\(type.dropFirst().dropLast()).self"
        guard name != ("application", "x-ndjson") else { return "HTTP.Body.lines(\(element))" }
        return "HTTP.Body.lines(\(element), type: \(Name.literal(name.type)), subtype: \(Name.literal(name.subtype)))"
    }

    private static func names(_ media: String) -> (type: String, subtype: String)? {
        var names = ArraySlice(media.prefix { $0 != ";" }.split(separator: "/").map { $0.filter { !$0.isWhitespace } })
        guard let type = names.popFirst(), let subtype = names.popFirst(), names.isEmpty, !type.contains("*"), !subtype.contains("*")
        else { return nil }
        return (type, subtype)
    }

    private mutating func answer(
        _ route: Route,
        _ symbol: String,
        in full: String,
        _ types: inout Types,
        _ written: inout Written
    ) throws(OpenAPI.Error) -> OpenAPI.Generator.Answer {
        let redirects = route.statuses.contains(where: \.isRedirect)
        guard route.statuses.count > 1 || !route.headers.isEmpty || redirects else {
            return try answer(route.reply, of: route, symbol, in: full, &types, &written)
        }
        let holder = "\(full).\(written.reply)"
        let named = (headers: written.name("Headers", of: symbol, isAlone: false), reply: written.name("Reply", of: symbol, isAlone: false))
        var headers = OpenAPI.Generator.Answer.Coded.nothing
        var coded: [String] = []
        if !route.headers.isEmpty {
            written.replies.append(try types.headers(named.headers, route.headers, in: holder, .reply).text)
            headers = .headers("\(holder).\(named.headers)")
            coded.append(OpenAPI.Generator.Offers.headers(headers.output))
        }
        var used: Set<String> = [named.headers, named.reply]
        var bodies: [(reply: Route.Reply, body: OpenAPI.Generator.Answer.Coded?)] = []
        let first = route.statuses.filter { $0.reply == route.reply }
        for status in first + route.statuses.filter({ $0.reply != route.reply }) {
            guard !bodies.contains(where: { $0.reply == status.reply }) else { continue }
            let name = status.reply == route.reply ? symbol : symbol + Name.capitalized(status.name)
            bodies.append((status.reply, try body(status.reply, of: route, name, in: holder, &types, &written, &used)))
        }
        let told = route.statuses.map { status in (status, bodies.first { $0.reply == status.reply }?.body) }
        let modelled = bodies.compactMap(\.body)
        let body: OpenAPI.Generator.Answer.Coded
        if modelled.isEmpty {
            body = .nothing
        } else if modelled.count == 1, told.allSatisfy({ $0.1 != nil || $0.0.isEmptied }) {
            body = redirects ? modelled[0].followed : told.contains { $0.1 == nil } ? modelled[0].optional : modelled[0]
        } else {
            types.declare(named.reply, in: holder)
            written.replies.append(
                "    public enum \(named.reply): Hashable, Sendable {\n"
                    + told.map { status, body in "        case \(status.name)\(body.map { "(\($0.output))" } ?? "")\n" }.joined() + "    }\n"
            )
            let type = "\(holder).\(named.reply)"
            types.cases[type] = told.reduce(into: [:]) { $0[$1.0.code] = $1.0.name }
            types.hoist([OpenAPI.Generator.Answer.Coded.coder(type, told)], into: type)
            let isJSON = told.allSatisfy { $0.1?.isJSON != false }
            body = .cases(type, isJSON: isJSON)
            coded.append(OpenAPI.Generator.Offers.reply(type, told))
        }
        if body.isCoded(outside: profile.namespace) { written.codes = true }
        let whole = OpenAPI.Generator.Answer.Coded.parts(headers, body, redirects: redirects)
        if whole.isJSON { written.coded += coded }
        return .init(result: " -> \(whole.output)", body: modelled.isEmpty ? "" : " -> \(body.output)", coder: whole)
    }

    private mutating func answer(
        _ reply: Route.Reply,
        of route: Route,
        _ symbol: String,
        in full: String,
        _ types: inout Types,
        _ written: inout Written
    ) throws(OpenAPI.Error) -> OpenAPI.Generator.Answer {
        var used: Set<String> = []
        let body = try body(reply, of: route, symbol, in: "\(full).\(written.reply)", &types, &written, &used)
        if body?.isCoded(outside: profile.namespace) == true { written.codes = true }
        let result = body.map { " -> \($0.output)" } ?? ""
        if case .value = reply { return .init(result: result, body: nil, coder: nil) }
        return .init(result: result, body: nil, coder: body)
    }

    private mutating func body(
        _ reply: Route.Reply,
        of route: Route,
        _ name: String,
        in holder: String,
        _ types: inout Types,
        _ written: inout Written,
        _ used: inout Set<String>
    ) throws(OpenAPI.Error) -> OpenAPI.Generator.Answer.Coded? {
        switch reply {
        case .none:
            return nil

        case .raw(let raw):
            return .raw(raw)

        case .other(let media):
            gaps.append(.init(operation: route.key, kind: .reply(media)))
            return nil

        case .value(let schema):
            let type = try types.type(schema, named: name, in: holder, .json, &written.replies, &used)
            guard type != "JSON", try types.schemas.nullable(schema) else { return .json(type) }
            return .nullable(type)

        case .markup(let schema, let root):
            let markup = try types.schemas.markup(schema)
            let type = try types.type(schema, named: name, in: holder, .xml, &written.replies, &used)
            let (coder, outermost) = try types.enveloped(schema, try types.coder(schema, type, .xml), as: markup.tag(root))
            return .markup(type, coder, as: outermost, within: try markup.outer)
        }
    }

    private mutating func route(_ call: OpenAPI.Generator.Call, _ operation: String, _ parts: [String], _ part: String?) -> String {
        var lines = [".\(call.route.method.rawValue)"]
        let taken = shadows[call.route.key]
        if !taken.isEmpty { lines.append("HTTP.Segments.Except(\(taken.map(Name.literal).joined(separator: ", ")))") }
        var literals = call.route.base.segments.map(\.description)
        var parameters = call.parameters[...]
        let isAddressed = call.route.argument != nil
        if isAddressed { lines.append("HTTP.Target.Address()") }
        let marked = call.route.parameters.filter { $0.place == .path && $0.holdsSlashes }.map(\.name)
        let reserved = Set(marked).union(profile.reserved)
        let segments = isAddressed ? [] : call.route.path.segments
        let isSlashed = segments.last?.parts.isEmpty == true
        let formatted = Set(profile.known.map(\.type))
        for (index, segment) in (isSlashed ? segments.dropLast() : segments[...]).enumerated() {
            guard case .parameter(let variable)? = segment.parts.first, let parameter = parameters.popFirst() else {
                literals.append(segment.description)
                continue
            }
            let ending = segment.parts.dropFirst().map(\.description).joined()
            let isPlain =
                !profile.addresses.contains(variable) && !reserved.contains(variable) && !formatted.contains(parameter.type)
                && !parameter.type.hasPrefix("\(profile.namespace).")
            if segments.count > 10, isPlain, let literal = literals.first, literals.count == 1 {
                var arguments = ["after: \(Name.literal(literal))"]
                if !ending.isEmpty { arguments.append("ending: \(Name.literal(ending))") }
                lines.append("HTTP.Segment.Value<\(parameter.type)>(\(arguments.joined(separator: ", ")))")
                literals = []
                continue
            }
            if !literals.isEmpty { lines.append(Name.literal(literals.joined(separator: "/"))) }
            literals = []
            if profile.addresses.contains(variable) {
                lines.append("HTTP.Segments.Address<\(parameter.type)>()")
            } else if reserved.contains(variable) {
                var arguments: [String] = []
                let following = segments.dropFirst(index + 1).count
                if following > 0 { arguments.append("following: \(following)") }
                if !ending.isEmpty { arguments.append("ending: \(Name.literal(ending))") }
                lines.append("HTTP.Segments.Reserved<\(parameter.type)>(\(arguments.joined(separator: ", ")))")
            } else if formatted.contains(parameter.type) || parameter.type.hasPrefix("\(profile.namespace).") {
                lines.append("HTTP.Segment.form(\(parameter.type).self)")
            } else {
                lines.append(
                    ending.isEmpty
                        ? "\\.\(parameter.label)" : "HTTP.Segment.Value<\(parameter.type)>(ending: \(Name.literal(ending)))"
                )
            }
        }
        if !literals.isEmpty { lines.append(Name.literal(literals.joined(separator: "/"))) }
        if isSlashed { lines.append("HTTP.Segment(\"\")") }
        if !isAddressed { lines += call.route.address.parts(marking: call.route.marks) }
        if let header = call.route.soap?.header { lines.append(header) }
        lines += call.fixed.map { "HTTP.Query.Pair(\(Name.literal($0.name)), \(Name.literal($0.value)))" }
        if isAddressed || call.route.address.header?.name.lowercased() != "accept" {
            if let stream = call.stream {
                lines.append(stream.accept)
            } else if case .raw(let raw) = call.route.reply, let accept = raw.accept {
                lines.append(accept)
            } else if let versioned = call.route.versioned {
                lines.append("HTTP.Header.Exact<HTTP.Router.Request>(.accept, .init(unchecked: \(Name.literal(versioned))))")
            }
        }
        var reply = ""
        if let stream = call.stream {
            reply = "\n    public static var stream: HTTP.Reply.Stream { \(stream.text) }\n"
            if stream.isMarkup {
                reply += "\n    public static var parts: HTTP.Reply.Stream.Parts<Part> { .markup(Part.markup) }\n"
            }
            if stream.kind == .bytes {
                reply += "\n    public static var parts: HTTP.Reply.Stream.Parts<Part> { .bytes }\n"
            }
            if let headers = call.answer.coder {
                reply += "\n    public static var headers: \(headers.type) { \(headers.value) }\n"
            }
        } else if let coder = call.answer.coder ?? (call.route.refusesSuccess ? call.answer.own : nil) {
            let failure = "\(profile.namespace).Failure"
            let refusal = call.route.refusesSuccess ? "\(failure).Refusal(withinSuccess: true)" : "\(failure).refusal"
            reply = """

                    public static var reply: HTTP.Reply.Answer<\(coder.type), \(failure).Refusal> {
                        .init(\(coder.value), or: \(refusal))
                    }

                """
        }
        let host =
            call.route.prefix.map { "HTTP.Target.Prefix(\(Name.literal($0)))" }
            ?? call.route.host.map { "HTTP.Target.Host(\(Name.literal($0.host)), from: \(Name.literal($0.from)))" }
            ?? call.route.origin.map { "HTTP.Target.Origin(\(Name.literal($0)))" }
        let signed = call.route.signing.map {
            "HTTP.Header.Exact<HTTP.Router.Request>(.init(unchecked: \"x-amz-signing-name\"), .init(unchecked: \(Name.literal($0))))"
        }
        if isAddressed { reply = "\n    public static var isAddressed: Bool { true }\n" + reply }
        let streaming = call.answer.coder == nil ? "HTTP.Streaming" : "HTTP.Headed"
        let conformance = part != nil ? streaming : call.answer.result.isEmpty ? "HTTP.Acknowledged" : "HTTP.Operation"
        let declared = part.map { "    public typealias Part = \($0)\n\n" } ?? ""
        return """
            extension \(operation): \(conformance) {
            \(declared)\
                @HTTP.Route<Input>.Builder
                public static var route: HTTP.Route<Input> {
            \((lines + parts + [signed, host].compactMap(\.self)).map { "        \($0)\n" }.joined())    }
            \(reply)}

            """
    }
}

extension OpenAPI.Generator.Contracts.Written {

    fileprivate func name(_ word: String, of symbol: String, isAlone: Bool) -> String {
        guard symbol.hasSuffix(word) else { return symbol + word }
        let isTaken = !isAlone || symbols.contains(String(symbol.dropLast(word.count)))
        return isTaken ? OpenAPI.Generator.Name.Free(taken: symbols.union([symbol]))(symbol) : symbol
    }
}
