#if Compiled
    public import JSON
    public import JSON_Macros

    extension Shop {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Address: Hashable, Sendable, JSON.Coded {
            public var street: String
            public var line: String?

            public init(street: String, line: String? = nil) {
                self.street = street
                self.line = line
            }
        }
    }
#endif
