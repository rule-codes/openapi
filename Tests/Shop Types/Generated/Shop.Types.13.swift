#if Compiled
    public import JSON
    public import JSON_Macros

    extension Shop {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Zip: Hashable, Sendable, JSON.Coded {
            public var path: String
            public var size: Int64?

            public init(path: String, size: Int64? = nil) {
                self.path = path
                self.size = size
            }
        }
    }
#endif
