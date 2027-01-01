#if Compiled
    public import Async_Sequence
    public import Form
    public import Form_Macros
    public import HTTP
    import HTTP_Router
    import HTTP_Router_Form
    public import HTTP_Router_Interface
    public import HTTP_Router_JSON
    public import HTTP_Router_Reply
    public import HTTP_Router_Stream
    import IETF_RFC_9110
    public import Interface
    import JSON
    public import Shop_Types

    extension ShopContracts.API.Orders {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Progress: Progress.Interface, Sendable {
            public protocol Interface {
                func getStream(orderId: String, _ query: ShopContracts.API.Orders.Progress.Request.GetQuery) async throws(Shop.Failure) -> Async.Sequence.Witness<Shop.Answer, Shop.Failure>
                func get(orderId: String, _ query: ShopContracts.API.Orders.Progress.Request.GetQuery) async throws(Shop.Failure) -> Shop.Answer
            }
        }
    }

    extension ShopContracts.API.Orders.Progress: HTTP.Interface {}

    extension ShopContracts.API.Orders.Progress.Get: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .get
            "v1/orders"
            \.orderId
            "progress"
            HTTP.Query.Pair("stream", "false")
            HTTP.Query.form(ShopContracts.API.Orders.Progress.Request.GetQuery.self)
        }
    }

    extension ShopContracts.API.Orders.Progress.GetStream: HTTP.Streaming {
        public typealias Part = Shop.Answer

        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .get
            "v1/orders"
            \.orderId
            "progress"
            HTTP.Query.Pair("stream", "true")
            HTTP.Header.Exact<HTTP.Router.Request>(.accept, .init(unchecked: "application/x-ndjson"))
            HTTP.Query.form(ShopContracts.API.Orders.Progress.Request.GetQuery.self)
        }

        public static var stream: HTTP.Reply.Stream { .init(.lines) }
    }

    extension ShopContracts.API.Orders.Progress {
        public enum Request {}
    }

    extension ShopContracts.API.Orders.Progress.Request {
        @Form(keys: .snake, arrays: .repeated)
        public struct GetQuery: Hashable, Sendable, Form.Coded {
            public var after: String?

            public init(after: String? = nil) {
                self.after = after
            }
        }
    }

    extension ShopContracts.API.Orders.Progress.Structure {
        public typealias Offered = Interface::Interface.Offer<
            Interface::Interface.Cons<ShopContracts.API.Orders.Progress.Get, Interface::Interface.Empty<ShopContracts.API.Orders.Progress>>,
            Interface::Interface.Empty<ShopContracts.API.Orders.Progress>
        >
    }
#endif
