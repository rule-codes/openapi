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
        var files = OpenAPI.Map<String>()
        let origins = Set(contracts.calls.compactMap(\.route.origin)).sorted()
        files["Support"] = Support(profile, origins: origins).text
        for (name, text) in contracts.files { files[name] = Support.file(text, codes: contracts.coding.contains(name)) }
        for (name, text) in chain.files { files[name] = Support.file(text) }
        for (name, text) in try types.named() { files[name] = Support.file(text) }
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
        return (Output(files: files, record: record, gaps: contracts.gaps, bases: bases), refusals)
    }
}
