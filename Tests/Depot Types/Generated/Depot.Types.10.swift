#if Compiled
    public import XML

    extension Depot {
        public enum ConditionType: Hashable, Sendable, XML.Coded, RawRepresentable, CustomStringConvertible {
            case new
            @available(*, deprecated, message: "Removed on 1 March 2030.")
            case used
            case other(String)
        }
    }

    extension Depot.ConditionType {
        @diagnose(DeprecatedDeclaration, as: ignored)
        public init(rawValue: String) {
            self =
                switch rawValue {
                case "New": .new
                case "Used": .used
                default: .other(rawValue)
                }
        }

        public var rawValue: String { description }

        @diagnose(DeprecatedDeclaration, as: ignored)
        public var description: String {
            switch self {
            case .new: "New"
            case .used: "Used"
            case .other(let value): value
            }
        }
    }
#endif
