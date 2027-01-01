#if Compiled
    public import Async_Sequence
    public import HTTP
    import HTTP_Router
    public import HTTP_Router_Interface
    public import HTTP_Router_Reply
    public import HTTP_Router_Stream
    import IETF_RFC_9110
    public import Interface
    public import Shop_Types

    extension ShopContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Tail: Tail.Interface, Sendable {
            public protocol Interface {
                func get() async throws(Shop.Failure) -> Async.Sequence.Witness<Shop.Tail, Shop.Failure>
            }
        }
    }

    extension ShopContracts.API.Tail: HTTP.Interface {}

    extension ShopContracts.API.Tail.Get: HTTP.Streaming {
        public typealias Part = Shop.Tail

        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .get
            "v1/tail"
            HTTP.Header.Exact<HTTP.Router.Request>(.accept, .init(unchecked: "application/vnd.amazon.eventstream"))
        }

        public static var stream: HTTP.Reply.Stream { .init(.messages()) }
    }

    extension ShopContracts.API.Tail.Structure {
        public typealias Offered = Interface::Interface.Offer<Interface::Interface.Empty<ShopContracts.API.Tail>, Interface::Interface.Empty<ShopContracts.API.Tail>>
    }
#endif
