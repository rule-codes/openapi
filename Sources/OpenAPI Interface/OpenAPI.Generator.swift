extension OpenAPI {

    public struct Generator: Sendable {

        public var document: OpenAPI.Document

        public var profile: Profile

        public init(_ document: OpenAPI.Document, profile: Profile) {
            self.document = document
            self.profile = profile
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
        var types = Types(document: document, profile: profile)
        var contracts = Contracts(profile)
        try contracts.write(with: &types)
        var chain = Chain(profile)
        chain.write(contracts.calls)
        var shared: OpenAPI.Map<String> = [:]
        var own: OpenAPI.Map<String> = [:]
        let origins = Set(contracts.calls.compactMap(\.route.origin)).sorted()
        shared["Support"] = Support(profile, origins: origins).text
        for (name, text) in contracts.files { own[name] = Support.file(text, codes: contracts.coding.contains(name)) }
        for (name, text) in chain.files { own[name] = Support.file(text) }
        for (name, text) in try types.named() { shared[name] = Support.file(text) }
        var record = Record(calls: chain.names, types: types.written, nested: types.nestedNames)
        var bases = OpenAPI.Map<String>()
        for call in contracts.calls {
            record.operations[call.route.key] = call.record
            if !call.route.base.segments.isEmpty { bases[call.route.key] = call.route.base.description }
        }
        let unknown = profile.operations.names.filter { record.operations[$0] == nil }
        let refusals =
            unknown.map { Refusal(kind: .operation, entry: $0, reason: .unknown) } + contracts.refusals + chain.refusals
            + types.refusals
        let output = Output(
            namespace: profile.namespace,
            types: shared,
            contracts: own,
            record: record,
            gaps: contracts.gaps,
            bases: bases,
            described: try described()
        )
        return (output, refusals)
    }
    private func described() throws(OpenAPI.Error) -> [String] {
        var described: [String] = []
        for (text, item) in document.paths?.items ?? [:] {
            let path = OpenAPI.Path(text)
            if let path, !(try Tree.place(of: item, at: path).segments.starts(with: profile.root.segments)) { continue }
            for method in OpenAPI.Method.allCases where item.operations[method] != nil {
                described.append(Route.key(method, path?.description ?? text))
            }
        }
        return described
    }
}
