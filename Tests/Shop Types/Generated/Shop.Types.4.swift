#if Compiled
    public import JSON
    public import JSON_Macros

    extension Shop {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Order: Hashable, Sendable, JSON.Coded {
            public let object: Shop.Order.Object
            public var id: String
            public var state: Shop.Order.State?
            public var buyer: Shop.Expandable<Shop.Buyer>?
            public var replaces: Shop.Indirect<Shop.Order>?
            public var attachments: [Shop.Attachment]?

            public init(id: String, state: Shop.Order.State? = nil, buyer: Shop.Expandable<Shop.Buyer>? = nil, replaces: Shop.Indirect<Shop.Order>? = nil, attachments: [Shop.Attachment]? = nil) {
                self.id = id
                self.state = state
                self.buyer = buyer
                self.replaces = replaces
                self.attachments = attachments
                self.object = .order
            }

            private init(object: Shop.Order.Object, id: String, state: Shop.Order.State?, buyer: Shop.Expandable<Shop.Buyer>?, replaces: Shop.Indirect<Shop.Order>?, attachments: [Shop.Attachment]?) {
                self.object = object
                self.id = id
                self.state = state
                self.buyer = buyer
                self.replaces = replaces
                self.attachments = attachments
            }
        }
    }

    extension Shop.Order.Object {
        public var description: String { rawValue }
    }

    extension Shop.Order.State {
        public init(rawValue: String) {
            self =
                switch rawValue {
                case "open": .open
                case "in_transit": .inTransit
                default: .other(rawValue)
                }
        }

        public var rawValue: String { description }

        public var description: String {
            switch self {
            case .open: "open"
            case .inTransit: "in_transit"
            case .other(let value): value
            }
        }
    }

    extension Shop.Order {
        public enum Object: String, Hashable, Sendable, JSON.Coded, CustomStringConvertible {
            case order
        }
    }

    extension Shop.Order {
        public enum State: Hashable, Sendable, JSON.Coded, RawRepresentable, CustomStringConvertible {
            case open
            case inTransit
            case other(String)
        }
    }
#endif
