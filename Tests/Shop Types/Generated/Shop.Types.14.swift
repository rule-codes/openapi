#if Compiled
    public import JSON
    public import JSON_Macros

    extension Shop {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Member: Hashable, Sendable, JSON.Coded {
            public var id: String
            public var nickname: String?
            public var address: Shop.Address?

            public init(id: String, nickname: String? = nil, address: Shop.Address? = nil) {
                self.id = id
                self.nickname = nickname
                self.address = address
            }
        }
    }
#endif
