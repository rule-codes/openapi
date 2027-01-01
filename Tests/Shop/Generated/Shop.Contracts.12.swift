#if Compiled
    public import Async_Sequence
    public import HTTP
    import HTTP_Router
    public import HTTP_Router_Interface
    public import HTTP_Router_JSON
    public import HTTP_Router_Reply
    public import HTTP_Router_Stream
    import IETF_RFC_9110
    public import Interface
    public import JSON
    public import JSON_Macros
    public import Shop_Types

    extension ShopContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Chat: Chat.Interface, Sendable {
            public protocol Interface {
                func createStream(_ request: ShopContracts.API.Chat.Request.Create) async throws(Shop.Failure) -> Async.Sequence.Witness<Shop.Answer, Shop.Failure>
                func create(_ request: ShopContracts.API.Chat.Request.Create) async throws(Shop.Failure) -> Shop.Buyer
            }
        }
    }

    extension ShopContracts.API.Chat: HTTP.Interface {}

    extension ShopContracts.API.Chat.Create: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "v1/chat"
            HTTP.Body.json(ShopContracts.API.Chat.Request.Create.self, marking: "stream", as: false)
        }
    }

    extension ShopContracts.API.Chat.CreateStream: HTTP.Streaming {
        public typealias Part = Shop.Answer

        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "v1/chat"
            HTTP.Header.Exact<HTTP.Router.Request>(.accept, .init(unchecked: "text/event-stream"))
            HTTP.Body.json(ShopContracts.API.Chat.Request.Create.self, marking: "stream", as: true)
        }

        public static var stream: HTTP.Reply.Stream { .init(.events) }
    }

    extension ShopContracts.API.Chat {
        public enum Request {}
    }

    extension ShopContracts.API.Chat.Request {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Create: Hashable, Sendable, JSON.Coded {
            public var question: String

            public init(question: String) {
                self.question = question
            }
        }
    }

    extension ShopContracts.API.Chat.Structure {
        public typealias Offered = Interface::Interface.Offer<
            Interface::Interface.Cons<ShopContracts.API.Chat.Create, Interface::Interface.Empty<ShopContracts.API.Chat>>,
            Interface::Interface.Empty<ShopContracts.API.Chat>
        >
    }
#endif
