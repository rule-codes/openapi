#if Compiled
    public import JSON

    extension Library {
        public enum Order: Hashable, Sendable, JSON.Coded, RawRepresentable, CustomStringConvertible {
            case titleAsc
            case titleDesc
            case other(String)
        }
    }

    extension Library.Order {
        public init(rawValue: String) {
            self =
                switch rawValue {
                case "TITLE_ASC": .titleAsc
                case "TITLE_DESC": .titleDesc
                default: .other(rawValue)
                }
        }

        public var rawValue: String { description }

        public var description: String {
            switch self {
            case .titleAsc: "TITLE_ASC"
            case .titleDesc: "TITLE_DESC"
            case .other(let value): value
            }
        }
    }
#endif
