#if Compiled
    public import JSON
    public import JSON_Macros

    extension Shop {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Counter: Hashable, Sendable, JSON.Coded {
            public var value: UInt64
            public var small: Int32?
            public var many: UInt32?
            public var size: UInt?
            public var steps: [UInt64]?
            public var status: Shop.Counter.Status?

            public init(value: UInt64, small: Int32? = nil, many: UInt32? = nil, size: UInt? = nil, steps: [UInt64]? = nil, status: Shop.Counter.Status? = nil) {
                self.value = value
                self.small = small
                self.many = many
                self.size = size
                self.steps = steps
                self.status = status
            }
        }
    }

    extension Shop.Counter.Status {
        public init(rawValue: String) {
            self =
                switch rawValue {
                case "PENDING": .pendingValue
                case "pending": .pending
                case "IN_PROGRESS": .inProgress
                default: .other(rawValue)
                }
        }

        public var rawValue: String { description }

        public var description: String {
            switch self {
            case .pendingValue: "PENDING"
            case .pending: "pending"
            case .inProgress: "IN_PROGRESS"
            case .other(let value): value
            }
        }
    }

    extension Shop.Counter {
        public enum Status: Hashable, Sendable, JSON.Coded, RawRepresentable, CustomStringConvertible {
            case pendingValue
            case pending
            case inProgress
            case other(String)
        }
    }
#endif
