#if Compiled
    public import JSON

    extension Library {
        public enum Genre: Hashable, Sendable, JSON.Coded, RawRepresentable, CustomStringConvertible {
            case novel
            case poetry
            case nonFiction
            case other(String)
        }
    }

    extension Library.Genre {
        public init(rawValue: String) {
            self =
                switch rawValue {
                case "NOVEL": .novel
                case "POETRY": .poetry
                case "NON_FICTION": .nonFiction
                default: .other(rawValue)
                }
        }

        public var rawValue: String { description }

        public var description: String {
            switch self {
            case .novel: "NOVEL"
            case .poetry: "POETRY"
            case .nonFiction: "NON_FICTION"
            case .other(let value): value
            }
        }
    }
#endif
