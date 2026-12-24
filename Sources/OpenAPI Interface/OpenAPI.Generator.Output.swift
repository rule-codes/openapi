extension OpenAPI.Generator {

    public struct Output: Sendable, Hashable {

        public var files: OpenAPI.Map<String>

        public var operations: OpenAPI.Map<String>

        public var types: OpenAPI.Map<String>

        public var gaps: [Gap]
    }
}
