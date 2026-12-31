extension OpenAPI.Generator {

    public struct Output: Sendable, Hashable {

        public var namespace: String

        public var module: String

        public var types: OpenAPI.Map<String>

        public var contracts: OpenAPI.Map<String>

        public var apart: OpenAPI.Map<String>

        public var record: Record

        public var gaps: [Gap]

        public var doubtful: [String]

        public var bases: OpenAPI.Map<String>

        public var fixed: OpenAPI.Map<String>

        public var described: [String]

        public var headers: OpenAPI.Map<[String]>

        public var replied: OpenAPI.Map<[String]>

        public var streamed: OpenAPI.Map<String>

        public var alone: [String]

        public var arguments: OpenAPI.Map<String>

        public var left: OpenAPI.Map<String>

        public var documentation: String?

        public var unread: OpenAPI.Map<String>

        var asked: OpenAPI.Map<String>

        var reached: OpenAPI.Map<[String]>

        var requests: OpenAPI.Map<String>

        var coding: Set<String>

        var formats: [OpenAPI.Generator.Format]

        var outer: String?

        var typesModule: String?

        var share: Int

        var contractsShare: Int

        var limit: Int

        var addressed: OpenAPI.Map<String>

        var marked: OpenAPI.Map<String>
    }
}

extension OpenAPI.Generator.Output {
    var scope: OpenAPI.Generator.Scope {
        OpenAPI.Generator.Scope(
            (types.map(\.element) + contracts.map(\.element) + apart.map(\.element)).reduce(into: []) { $0.formUnion(OpenAPI.Generator.Scope.declared(in: $1)) }
        )
    }
}
