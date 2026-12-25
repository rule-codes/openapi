extension OpenAPI.Generator {

    public struct Output: Sendable, Hashable {

        public var files: OpenAPI.Map<String>

        public var record: Record

        public var gaps: [Gap]

        public var bases: OpenAPI.Map<String>

        public var described: [String]
    }
}
