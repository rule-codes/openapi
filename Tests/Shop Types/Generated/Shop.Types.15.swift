#if Compiled
    public import JSON
    public import JSON_Macros

    extension Shop {
        @Coded(keys: .snake, nulls: .omitted)
        public struct AddressPatch: Hashable, Sendable, JSON.Coded {
            public var street: String
            public var line: JSON.Change<String>

            public init(street: String, line: JSON.Change<String> = .kept) {
                self.street = street
                self.line = line
            }
        }
    }
#endif
