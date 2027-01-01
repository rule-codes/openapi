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
        public struct Selection: Selection.Interface, Sendable {
            public protocol Interface {
                func create() async throws(Shop.Failure) -> Async.Sequence.Witness<Shop.Selection, Shop.Failure>
            }
        }
    }

    extension ShopContracts.API.Selection: HTTP.Interface {}

    extension ShopContracts.API.Selection.Create: HTTP.Streaming {
        public typealias Part = Shop.Selection

        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "v1/selection"
            HTTP.Header.Exact<HTTP.Router.Request>(.accept, .init(unchecked: "application/vnd.amazon.eventstream"))
        }

        public static var stream: HTTP.Reply.Stream { .init(.messages(["Records": .init(payload: .bytes("Payload"), headers: ["Part"]), "Stats": .init(payload: .value("Scan"))])) }

        public static var parts: HTTP.Reply.Stream.Parts<Part> { .markup(Part.markup) }
    }

    extension ShopContracts.API.Selection.Structure {
        public typealias Offered = Interface::Interface.Offer<Interface::Interface.Empty<ShopContracts.API.Selection>, Interface::Interface.Empty<ShopContracts.API.Selection>>
    }
#endif
