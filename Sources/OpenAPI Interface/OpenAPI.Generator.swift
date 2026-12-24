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

    public func output() throws(OpenAPI.Error) -> Output {
        var types = Types(document: document, profile: profile)
        var contracts = Contracts(profile)
        try contracts.write(with: &types)
        var chain = Chain(profile)
        chain.write(contracts.calls)
        var files = OpenAPI.Map<String>()
        files[profile.namespace] = Support(profile).text
        for (name, text) in contracts.files { files[name] = Support.imports + "\n" + text }
        for (name, text) in chain.files { files[name] = Support.imports + "\n" + text }
        for (name, text) in try types.named() { files[name] = Support.imports + "\n" + text }
        var names = OpenAPI.Map<String>()
        for call in contracts.calls { names[call.route.key] = call.record }
        return Output(files: files, operations: names, types: types.written, gaps: contracts.gaps)
    }
}
