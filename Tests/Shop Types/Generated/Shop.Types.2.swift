#if Compiled
    public import JSON
    public import JSON_Macros

    extension Shop {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Answer: Hashable, Sendable, JSON.Coded {
            public var text: String
            public var done: Bool?

            public init(text: String, done: Bool? = nil) {
                self.text = text
                self.done = done
            }
        }
    }
#endif
