extension OpenAPI {

    public struct Generator: Sendable {

        public var document: OpenAPI.Document

        public var profile: Profile

        public var record: Record

        public init(_ document: OpenAPI.Document, profile: Profile, record: Record = Record()) {
            self.document = document
            self.profile = profile
            self.record = record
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
        let (document, unfit) = Formats(profile).applied(to: document)
        var types = Types(document: document, profile: profile, record: record)
        var contracts = Contracts(profile)
        try contracts.write(with: &types)
        var chain = Chain(profile)
        chain.write(contracts.calls)
        var shared: OpenAPI.Map<String> = [:]
        var own: OpenAPI.Map<String> = [:]
        let origins = Set(contracts.calls.compactMap(\.route.origin)).sorted()
        for (name, text) in contracts.files { own[name] = Support.file(text, codes: contracts.coding.contains(name), formats: profile.known) }
        for (name, text) in chain.files { own[name] = Support.file(text, formats: profile.known) }
        for (name, text) in try types.named() { shared[name] = Support.file(text, formats: profile.known) }
        let records = profile.records.compactMap { name in
            types.schemas.document.components?.schemas?[name].map { schema in
                Types.Root(operation: name, place: "record", schema: schema)
            }
        }
        let unheld = try types.unheld(below: contracts.roots + records)
        let support = Support(profile, origins: origins, servers: document.servers ?? [], beside: Set(types.written.map(\.element)))
        var offers = contracts.offers
        offers.write(renamed: support.renamed)
        for (name, text) in shared { shared[name] = support.renamed(text) }
        for (name, text) in own { own[name] = support.renamed(text) }
        let helpers = support.text(for: shared.map(\.element) + own.map(\.element), types: shared.map(\.element))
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
        let unknown = profile.operations.names.filter { record.operations[$0] == nil }
        let described = try described()
        let headerNames = Set(described.flatMap { ($0.headers + $0.replied).map { $0.name.lowercased() } })
        let unheard = profile.omitted.filter { !headerNames.contains($0.lowercased()) }
        let variables = Set(contracts.calls.flatMap(\.route.variables))
        let unmatched = profile.reserved.filter { !variables.contains($0) }
        let routed = Set(contracts.calls.map(\.route.key))
        let unstreamed = profile.streams.names.filter { !routed.contains($0) }
        let unaddressed = profile.addresses.filter { !variables.contains($0) }
        let refusals =
            unknown.map { Refusal(kind: .operation, entry: $0, reason: .unknown) } + contracts.refusals + chain.refusals
            + types.refusals + unfit + unheard.map { Refusal(kind: .header, entry: $0, reason: .unknown) }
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
            module: profile.module ?? profile.namespace,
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
            reached: chain.reached,
            requests: contracts.requests,
            coding: contracts.coding,
            formats: profile.known,
            outer: profile.outer,
            addressed: contracts.addressed.names.reduce(into: [:]) { $0[$1] = contracts.addressed[$1].map(support.renamed) }
        )
        return (output, refusals)
    }

    private typealias Described = (key: String, headers: [OpenAPI.Parameter], replied: [OpenAPI.Parameter])

    private func described() throws(OpenAPI.Error) -> [Described] {
        var described: [Described] = []
        for (text, item) in document.paths?.items ?? [:] {
            let address = Address(text)
            let path = address.template.path
            if let path, !(try Tree.place(of: item, at: path).segments.starts(with: profile.root.segments)) { continue }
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
