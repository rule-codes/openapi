extension OpenAPI.Generator {

    public struct Output: Sendable, Hashable {

        public var namespace: String

        public var module: String

        public var types: OpenAPI.Map<String>

        public var contracts: OpenAPI.Map<String>

        public var record: Record

        public var gaps: [Gap]

        public var bases: OpenAPI.Map<String>

        public var fixed: OpenAPI.Map<String>

        public var described: [String]

        public var headers: OpenAPI.Map<[String]>

        public var replied: OpenAPI.Map<[String]>

        public var counts: OpenAPI.Map<Int>

        var reached: OpenAPI.Map<[String]>

        var requests: OpenAPI.Map<String>

        var formats: [OpenAPI.Generator.Format]
    }
}
