#if Compiled
    public import JSON
    public import JSON_Macros

    extension Shop {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Buyer: Hashable, Sendable, JSON.Coded {
            public let object: Shop.Buyer.Object
            public var name: String

            public init(name: String) {
                self.name = name
                self.object = .buyer
            }

            private init(object: Shop.Buyer.Object, name: String) {
                self.object = object
                self.name = name
            }
        }
    }

    extension Shop.Buyer.Object {
        public var description: String { rawValue }
    }

    extension Shop.Buyer {
        public enum Object: String, Hashable, Sendable, JSON.Coded, CustomStringConvertible {
            case buyer
        }
    }
#endif
