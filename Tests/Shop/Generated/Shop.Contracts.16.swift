#if Compiled
    public import Async_Sequence
    public import HTTP
    import HTTP_Router
    public import HTTP_Router_Interface
    public import HTTP_Router_Reply
    public import HTTP_Router_Stream
    import IETF_RFC_9110
    public import Interface
    public import JSON
    public import JSON_Macros
    public import Shop_Types

    extension ShopContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Alerts: Alerts.Interface, Sendable {
            public protocol Interface {
                func get() async throws(Shop.Failure) -> Async.Sequence.Witness<ShopContracts.API.Alerts.Reply.Get, Shop.Failure>
            }
        }
    }

    extension ShopContracts.API.Alerts: HTTP.Interface {}

    extension ShopContracts.API.Alerts.Get: HTTP.Streaming {
        public typealias Part = ShopContracts.API.Alerts.Reply.Get

        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .get
            "v1/alerts"
            HTTP.Header.Exact<HTTP.Router.Request>(.accept, .init(unchecked: "text/event-stream"))
        }

        public static var stream: HTTP.Reply.Stream { .init(.named) }
    }

    extension ShopContracts.API.Alerts {
        public enum Reply {}
    }

    extension ShopContracts.API.Alerts.Reply {
        public enum Get: Hashable, Sendable, JSON.Coded {
            indirect case order(ShopContracts.API.Alerts.Reply.Get.Order)
            indirect case done(ShopContracts.API.Alerts.Reply.Get.Done)
            case other(JSON)
        }
    }

    extension ShopContracts.API.Alerts.Structure {
        public typealias Offered = Interface::Interface.Offer<Interface::Interface.Empty<ShopContracts.API.Alerts>, Interface::Interface.Empty<ShopContracts.API.Alerts>>
    }

    extension ShopContracts.API.Alerts.Reply.Get.Order.Event {
        public var description: String { rawValue }
    }

    extension ShopContracts.API.Alerts.Reply.Get.Order {
        public enum Event: String, Hashable, Sendable, JSON.Coded, CustomStringConvertible {
            case order
        }
    }

    extension ShopContracts.API.Alerts.Reply.Get.Done.Event {
        public var description: String { rawValue }
    }

    extension ShopContracts.API.Alerts.Reply.Get.Done {
        public enum Event: String, Hashable, Sendable, JSON.Coded, CustomStringConvertible {
            case done
        }
    }

    extension ShopContracts.API.Alerts.Reply.Get {
        public static var coder: Shop.Alternatives<Self> {
            .init(
                read: { (json: JSON) throws(JSON.Error) in
                    if json.isObject && json["event"] == .string("order") { return .order(try ShopContracts.API.Alerts.Reply.Get.Order.coder.parse(json: json)) }
                    if json.isObject && json["event"] == .string("done") { return .done(try ShopContracts.API.Alerts.Reply.Get.Done.coder.parse(json: json)) }
                    return .other(json)
                },
                write: { (value: Self) throws(JSON.Error) in
                    switch value {
                    case .order(let value): try ShopContracts.API.Alerts.Reply.Get.Order.coder.json(value)
                    case .done(let value): try ShopContracts.API.Alerts.Reply.Get.Done.coder.json(value)
                    case .other(let value): value
                    }
                }
            )
        }
    }

    extension ShopContracts.API.Alerts.Reply.Get {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Order: Hashable, Sendable, JSON.Coded {
            public let event: ShopContracts.API.Alerts.Reply.Get.Order.Event
            public var data: Shop.Answer

            public init(data: Shop.Answer) {
                self.data = data
                self.event = .order
            }

            private init(event: ShopContracts.API.Alerts.Reply.Get.Order.Event, data: Shop.Answer) {
                self.event = event
                self.data = data
            }
        }
    }

    extension ShopContracts.API.Alerts.Reply.Get {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Done: Hashable, Sendable, JSON.Coded {
            public let event: ShopContracts.API.Alerts.Reply.Get.Done.Event
            public var data: String

            public init(data: String) {
                self.data = data
                self.event = .done
            }

            private init(event: ShopContracts.API.Alerts.Reply.Get.Done.Event, data: String) {
                self.event = event
                self.data = data
            }
        }
    }
#endif
