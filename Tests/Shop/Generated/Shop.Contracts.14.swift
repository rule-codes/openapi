#if Compiled
    public import Async_Sequence
    public import HTTP
    import HTTP_Router
    public import HTTP_Router_Interface
    public import HTTP_Router_JSON
    public import HTTP_Router_Reply
    public import HTTP_Router_Stream
    public import IETF_RFC_3986
    import IETF_RFC_9110
    public import Interface
    import JSON
    public import Shop_Types

    extension ShopContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Replay: Replay.Interface, Sendable {
            public protocol Interface {
                func getStream(url: IETF.RFC.`3986`.URI) async throws(Shop.Failure) -> Async.Sequence.Witness<Shop.Answer, Shop.Failure>
                func get(url: IETF.RFC.`3986`.URI) async throws(Shop.Failure) -> Shop.Buyer
            }
        }
    }

    extension ShopContracts.API.Replay: HTTP.Interface {}

    extension ShopContracts.API.Replay.Get: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .get
            HTTP.Target.Address()
        }

        public static var isAddressed: Bool { true }
    }

    extension ShopContracts.API.Replay.GetStream: HTTP.Streaming {
        public typealias Part = Shop.Answer

        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .get
            HTTP.Target.Address()
            HTTP.Header.Exact<HTTP.Router.Request>(.accept, .init(unchecked: "text/event-stream"))
        }

        public static var isAddressed: Bool { true }

        public static var stream: HTTP.Reply.Stream { .init(.events) }
    }

    extension ShopContracts.API.Replay.Structure {
        public typealias Offered = Interface::Interface.Offer<Interface::Interface.Empty<ShopContracts.API.Replay>, Interface::Interface.Empty<ShopContracts.API.Replay>>
    }
#endif
