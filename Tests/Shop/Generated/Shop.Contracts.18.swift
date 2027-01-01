#if Compiled
    public import Async_Sequence
    import Coder_Macros
    public import Form
    public import Form_Macros
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Form
    public import HTTP_Router_Interface
    public import HTTP_Router_Reply
    public import HTTP_Router_Stream
    public import IETF_RFC_9110
    public import Interface
    public import Shop_Types

    extension ShopContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Watch: Watch.Interface, Sendable {
            public protocol Interface {
                func get() async throws(Shop.Failure) -> HTTP.Reply.Message<ShopContracts.API.Watch.Reply.GetHeaders, Async.Sequence.Witness<Shop.Tail, Shop.Failure>>
            }
        }
    }

    extension ShopContracts.API.Watch: HTTP.Interface {}

    extension ShopContracts.API.Watch.Get: HTTP.Headed {
        public typealias Part = Shop.Tail

        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .get
            "v1/watch"
            HTTP.Header.Exact<HTTP.Router.Request>(.accept, .init(unchecked: "application/vnd.amazon.eventstream"))
            HTTP.Target.Prefix("stream-")
        }

        public static var stream: HTTP.Reply.Stream { .init(.messages()) }

        public static var headers: HTTP.Header.Form<HTTP.Router.Response, ShopContracts.API.Watch.Reply.GetHeaders> { HTTP.Header.reply(ShopContracts.API.Watch.Reply.GetHeaders.self) }
    }

    extension ShopContracts.API.Watch {
        public enum Reply {}
    }

    extension ShopContracts.API.Watch.Reply {
        public struct GetHeaders: Hashable, HTTP.Header.Record {
            public var xShard: String?
            public var contentType: String?

            public init(xShard: String? = nil, contentType: String? = nil) {
                self.xShard = xShard
                self.contentType = contentType
            }
        }
    }

    extension ShopContracts.API.Watch.Structure {
        public typealias Offered = Interface::Interface.Offer<Interface::Interface.Empty<ShopContracts.API.Watch>, Interface::Interface.Empty<ShopContracts.API.Watch>>
    }

    extension ShopContracts.API.Watch.Reply.GetHeaders {
        public static var names: [String] { ["X-Shard", "Content-Type"] }
        public static var lists: [String] { [] }
        public static var prefixes: [String] { [] }

        public init(values: Values, prefixed: [String: [String: String]]) {
            self.init(xShard: values.xShard, contentType: values.contentType)
        }

        public var values: Values { .init(xShard: xShard, contentType: contentType) }

        public var prefixed: [String: [String: String]] { [:] }
    }

    extension ShopContracts.API.Watch.Reply.GetHeaders {
        @Form(keys: .snake, arrays: .repeated)
        public struct Values: Hashable, Sendable, Form.Coded {
            @Named("X-Shard")
            public var xShard: String?
            @Named("Content-Type")
            public var contentType: String?

            public init(xShard: String? = nil, contentType: String? = nil) {
                self.xShard = xShard
                self.contentType = contentType
            }
        }
    }
#endif
