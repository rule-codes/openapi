extension OpenAPI.Generator {

    public struct Profile: Sendable, Hashable {

        public var namespace: String

        public var root: OpenAPI.Path

        public init(namespace: String, root: OpenAPI.Path = OpenAPI.Path([])) {
            self.namespace = namespace
            self.root = root
        }
    }
}
