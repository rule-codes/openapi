public import GraphQL

extension OpenAPI {

    public struct Generator: Sendable {

        public var document: OpenAPI.Document

        public var profile: Profile

        public var record: Record

        public var schema: GraphQL.Schema?

        public init(_ document: OpenAPI.Document, profile: Profile, record: Record = Record(), schema: GraphQL.Schema? = nil) {
            self.document = document
            self.profile = profile
            self.record = record
            self.schema = schema
        }
    }
}

extension OpenAPI.Generator {

    public func output() throws(Error) -> Output {
        let (output, refusals): (Output, [Refusal])
        do throws(OpenAPI.Error) {
            (output, refusals) = try written()
        } catch {
            throw .description(error)
        }
        guard refusals.isEmpty else { throw .profile(refusals) }
        return output
    }

    private func written() throws(OpenAPI.Error) -> (Output, [Refusal]) {
        var queries = profile.queries.flatMap { stated in schema.map { Queries($0, profile, stated, beside: document) } }
        let whole = try queries?.described(document) ?? document
        let (formatted, unfit) = Formats(profile).applied(to: whole)
        var sharing = Sharing(recorded: record.types.names)
        let (document, suggested) = profile.shared ? sharing.applied(to: formatted) : (formatted, [:])
        var types = Types(document: document, profile: profile, record: record, suggested: suggested)
        types.ordinary = try types.schemas.ordinary(beside: profile.records)
        queries?.name(with: &types)
        var contracts = Contracts(profile)
        try contracts.write(with: &types)
        var chain = Chain(profile)
        chain.write(contracts.calls)
        try queries?.write(with: &types, contracts.calls, beside: chain.names.map(\.element))
        var shared: OpenAPI.Map<String> = [:]
        var own: OpenAPI.Map<String> = [:]
        let origins = Set(contracts.calls.compactMap(\.route.origin)).sorted()
        for (name, text) in contracts.files { own[name] = Support.file(text, codes: contracts.coding.contains(name), formats: profile.known) }
        for (name, text) in chain.files { own[name] = Support.file(text, formats: profile.known) }
        for (name, text) in queries?.files ?? [:] {
            let file = Support.file(text, formats: profile.known)
            if name.hasPrefix("Types.") { shared[name] = file } else { own[name] = file }
        }
        let fault = types.faulted()
        if let fault { shared["Types.\(Types.fault)"] = Support.file(fault.text, formats: profile.known) }
        for (name, text) in try types.named() { shared[name] = Support.file(text, formats: profile.known) }
        let records = profile.records.compactMap { name in
            types.schemas.document.components?.schemas?[name].map { schema in
                Types.Root(operation: name, place: "record", schema: schema)
            }
        }
        let unheld = try types.unheld(below: contracts.roots + records + [fault?.root].compactMap(\.self))
        let support = Support(profile, origins: origins, servers: document.servers ?? [], beside: Set(types.written.map(\.element)))
        var offers = contracts.offers
        offers.write(renamed: support.renamed)
        for (name, text) in shared { shared[name] = support.renamed(text) }
        for (name, text) in own { own[name] = support.renamed(text) }
        let helpers = support.text(for: shared.map(\.element) + own.map(\.element))
        shared["Support"] = helpers.types
        var apart: OpenAPI.Map<String> = [:]
        if let text = helpers.apart { apart[support.joined] = text }
        var record = Record(
            calls: chain.names,
            types: types.written,
            nested: types.nestedNames,
            cases: types.cases,
            placeholders: profile.placeholders.sorted()
        )
        var bases = OpenAPI.Map<String>()
        var fixed = OpenAPI.Map<String>()
        var streamed = OpenAPI.Map<String>()
        var alone: [String] = []
        for call in contracts.calls {
            record.operations[call.key] = call.record
            if let stream = call.stream {
                streamed[call.route.key] = Address.suffix(call.fixed)
                if stream.isAlone { alone.append(call.route.key) }
                guard stream.isAlone else { continue }
            }
            if !call.route.base.segments.isEmpty { bases[call.route.key] = call.route.base.description }
            if !call.route.fixed.isEmpty { fixed[call.route.key] = Address.suffix(call.route.fixed) }
        }
        for (field, call) in queries?.calls ?? [:] { record.calls[field] = call }
        let unknown = profile.operations.names.filter { record.operations[$0] == nil }
        var described = try described(document)
        let entries: [String: Described] = described.reduce(into: [:]) { $0[$1.key] = $1 }
        for call in contracts.calls where call.route.address.header != nil {
            guard let main = call.route.variant, var entry = entries[main] else { continue }
            entry.key = call.route.key
            described.append(entry)
        }
        let headerNames = Set(described.flatMap { ($0.headers + $0.replied).map { $0.name.lowercased() } })
        let unheard = profile.omitted.filter { !headerNames.contains($0.lowercased()) }
        let variables = Set(contracts.calls.flatMap(\.route.variables))
        let unmatched = profile.reserved.filter { !variables.contains($0) }
        let routed = Set(contracts.calls.map(\.route.key))
        let unstreamed = profile.streams.names.filter { !routed.contains($0) }
        let unaddressed = profile.addresses.filter { !variables.contains($0) }
        let refusals =
            unknown.map { Refusal(kind: .operation, entry: $0, reason: .unknown) } + contracts.refusals + chain.refusals
            + types.refusals + (queries?.refusals ?? []) + unfit + unheard.map { Refusal(kind: .header, entry: $0, reason: .unknown) }
            + unmatched.map { Refusal(kind: .parameter, entry: $0, reason: .unknown) }
            + unstreamed.map { Refusal(kind: .stream, entry: $0, reason: .unknown) }
            + unaddressed.map { Refusal(kind: .address, entry: $0, reason: .unknown) }
        var headers = OpenAPI.Map<[String]>()
        var replied = OpenAPI.Map<[String]>()
        for operation in described {
            let names = Route.headers(operation.headers, omitting: profile.omitted).map(\.name)
            if !names.isEmpty { headers[operation.key] = names }
            let answered = Route.kept(operation.replied, omitting: profile.omitted).map(\.name)
            if !answered.isEmpty { replied[operation.key] = answered }
        }
        let output = Output(
            namespace: profile.namespace,
            module: profile.module ?? Name.bare(profile.namespace),
            types: shared,
            contracts: own,
            apart: apart,
            record: record,
            gaps: contracts.gaps + unheld,
            doubtful: contracts.calls.filter { $0.route.isDoubtful && self.record.operations[$0.key] == nil }.map(\.route.key),
            bases: bases,
            fixed: fixed,
            described: described.map(\.key),
            headers: headers,
            replied: replied,
            streamed: streamed,
            alone: alone,
            arguments: offers.files,
            left: offers.left,
            documentation: queries?.documentation,
            unread: queries?.left ?? [:],
            asked: queries?.asked ?? [:],
            reached: chain.reached,
            requests: contracts.requests,
            coding: contracts.coding,
            formats: profile.known,
            outer: profile.outer,
            typesModule: profile.typesModule,
            share: profile.typesShare,
            contractsShare: profile.contractsShare,
            limit: profile.files,
            addressed: contracts.addressed.names.reduce(into: [:]) { $0[$1] = contracts.addressed[$1].map(support.renamed) },
            marked: contracts.marked.names.reduce(into: [:]) { $0[$1] = contracts.marked[$1].map(support.renamed) }
        )
        return (output, refusals)
    }

    private typealias Described = (key: String, headers: [OpenAPI.Parameter], replied: [OpenAPI.Parameter])

    private func described(_ document: OpenAPI.Document) throws(OpenAPI.Error) -> [Described] {
        var described: [Described] = []
        for (text, item) in document.paths?.items ?? [:] {
            let address = Address(text)
            let path = address.template.path
            if let path, profile.dropped(from: try Tree.place(of: item, at: path).segments) == nil { continue }
            for method in OpenAPI.Method.allCases {
                guard let operation = item.operations[method] else { continue }
                let parameters = try Route.parameters(operation, item, document)
                described.append(
                    (
                        key: Route.key(method, (path?.description ?? address.template.description) + address.suffix),
                        headers: parameters.filter { $0.place == .header && !address.fixes($0) },
                        replied: try Route.replied(operation, document)
                    )
                )
            }
        }
        return described
    }
}

extension OpenAPI.Generator: Swift.Equatable {}
extension OpenAPI.Generator: Swift.Hashable {}
