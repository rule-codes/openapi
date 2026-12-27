#if Compiled
    public import JSON
    public import JSON_Macros

    extension Library {
        @Coded(keys: .snake, nulls: .omitted)
        public struct PersonInput: Hashable, Sendable, JSON.Coded {
            public var name: String
            public var card: Int32?

            public init(name: String, card: Int32? = nil) {
                self.name = name
                self.card = card
            }
        }
    }
#endif
