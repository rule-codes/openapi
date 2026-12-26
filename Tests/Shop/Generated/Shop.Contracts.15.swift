#if Compiled
    public import Byte
    import Coder_Macros
    public import Form
    public import Form_Macros
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Form
    public import HTTP_Router_Interface
    public import HTTP_Router_Reply
    public import IETF_RFC_9110
    public import Interface
    public import Shop_Types

    extension ShopContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Raw: Raw.Interface, Sendable {
            public protocol Interface {
                func get(fileId: String) async throws(Shop.Failure) -> HTTP.Reply.Message<ShopContracts.API.Raw.Reply.GetHeaders, [Byte]>
                func head(fileId: String) async throws(Shop.Failure) -> HTTP.Reply.Message<ShopContracts.API.Raw.Reply.HeadHeaders, HTTP.Reply.Nothing>
            }
        }
    }

    extension ShopContracts.API.Raw: HTTP.Interface {}

    extension ShopContracts.API.Raw.Get: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .get
            "v1/raw"
            \.fileId
        }

        public static var reply: HTTP.Reply.Answer<HTTP.Reply.Parts<HTTP.Header.Form<HTTP.Router.Response, ShopContracts.API.Raw.Reply.GetHeaders>, HTTP.Reply.Octets>, Shop.Failure.Refusal> {
            .init(HTTP.Reply.Parts(HTTP.Header.reply(ShopContracts.API.Raw.Reply.GetHeaders.self), HTTP.Reply.Octets()), or: Shop.Failure.refusal)
        }
    }

    extension ShopContracts.API.Raw.Head: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .head
            "v1/raw"
            \.fileId
        }

        public static var reply: HTTP.Reply.Answer<HTTP.Reply.Parts<HTTP.Header.Form<HTTP.Router.Response, ShopContracts.API.Raw.Reply.HeadHeaders>, HTTP.Reply.Nothing>, Shop.Failure.Refusal> {
            .init(HTTP.Reply.Parts(HTTP.Header.reply(ShopContracts.API.Raw.Reply.HeadHeaders.self), HTTP.Reply.Nothing()), or: Shop.Failure.refusal)
        }
    }

    extension ShopContracts.API.Raw {
        public enum Reply {}
    }

    extension ShopContracts.API.Raw.Reply {
        public struct GetHeaders: Hashable, Sendable, HTTP.Header.Record {
            public var contentType: String?

            public init(contentType: String? = nil) {
                self.contentType = contentType
            }
        }
    }

    extension ShopContracts.API.Raw.Reply {
        public struct HeadHeaders: Hashable, Sendable, HTTP.Header.Record {
            public var contentType: String?

            public init(contentType: String? = nil) {
                self.contentType = contentType
            }
        }
    }

    extension ShopContracts.API.Raw.Structure {
        public typealias Offered = Interface::Interface.Offer<
            Interface::Interface.Cons<ShopContracts.API.Raw.Head, Interface::Interface.Empty<ShopContracts.API.Raw>>,
            Interface::Interface.Empty<ShopContracts.API.Raw>
        >
    }

    extension ShopContracts.API.Raw.Reply.GetHeaders {
        public static var names: [String] { ["Content-Type"] }
        public static var lists: [String] { [] }
        public static var prefixes: [String] { [] }

        public init(values: Values, prefixed: [String: [String: String]]) {
            self.init(contentType: values.contentType)
        }

        public var values: Values { .init(contentType: contentType) }

        public var prefixed: [String: [String: String]] { [:] }
    }

    extension ShopContracts.API.Raw.Reply.GetHeaders {
        @Form(keys: .snake, arrays: .repeated)
        public struct Values: Hashable, Sendable, Form.Coded {
            @Named("Content-Type")
            public var contentType: String?

            public init(contentType: String? = nil) {
                self.contentType = contentType
            }
        }
    }

    extension ShopContracts.API.Raw.Reply.HeadHeaders {
        public static var names: [String] { ["Content-Type"] }
        public static var lists: [String] { [] }
        public static var prefixes: [String] { [] }

        public init(values: Values, prefixed: [String: [String: String]]) {
            self.init(contentType: values.contentType)
        }

        public var values: Values { .init(contentType: contentType) }

        public var prefixed: [String: [String: String]] { [:] }
    }

    extension ShopContracts.API.Raw.Reply.HeadHeaders {
        @Form(keys: .snake, arrays: .repeated)
        public struct Values: Hashable, Sendable, Form.Coded {
            @Named("Content-Type")
            public var contentType: String?

            public init(contentType: String? = nil) {
                self.contentType = contentType
            }
        }
    }
#endif
