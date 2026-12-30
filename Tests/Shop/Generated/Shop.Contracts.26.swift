#if Compiled
    public import Byte
    import Coder_Macros
    public import Form
    public import Form_JSON
    public import Form_Macros
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Form
    public import HTTP_Router_Interface
    public import HTTP_Router_Reply
    public import IETF_RFC_9110
    public import Interface
    public import JSON
    public import JSON_Macros
    public import Shop_Types

    extension ShopContracts.API.Zips {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Download: Download.Interface, Sendable {
            public protocol Interface {
                func create(
                    _ query: ShopContracts.API.Zips.Download.Request.CreateQuery,
                    _ headers: ShopContracts.API.Zips.Download.Request.CreateHeaders
                ) async throws(Shop.Failure) -> HTTP.Reply.Message<ShopContracts.API.Zips.Download.Reply.CreateHeaders, [Byte]>
            }
        }
    }

    extension ShopContracts.API.Zips.Download: HTTP.Interface {}

    extension ShopContracts.API.Zips.Download.Create: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "v1/zips/download"
            HTTP.Query.form(ShopContracts.API.Zips.Download.Request.CreateQuery.self)
            HTTP.Header.record(ShopContracts.API.Zips.Download.Request.CreateHeaders.self)
        }

        public static var reply:
            HTTP.Reply.Answer<HTTP.Reply.Parts<HTTP.Header.Form<HTTP.Router.Response, ShopContracts.API.Zips.Download.Reply.CreateHeaders>, HTTP.Reply.Octets>, Shop.Failure.Refusal>
        {
            .init(HTTP.Reply.Parts(HTTP.Header.reply(ShopContracts.API.Zips.Download.Reply.CreateHeaders.self), HTTP.Reply.Octets()), or: Shop.Failure.refusal)
        }
    }

    extension ShopContracts.API.Zips.Download {
        public enum Request {}
    }

    extension ShopContracts.API.Zips.Download.Request {
        @Form(keys: .snake, arrays: .repeated)
        public struct CreateQuery: Hashable, Sendable, Form.Coded {
            public var fields: JSON.Text<[ShopContracts.API.Zips.Download.Request.CreateQuery.FieldsValue]>?

            public init(fields: JSON.Text<[ShopContracts.API.Zips.Download.Request.CreateQuery.FieldsValue]>? = nil) {
                self.fields = fields
            }
        }
    }

    extension ShopContracts.API.Zips.Download.Request {
        public struct CreateHeaders: Hashable, Sendable, HTTP.Header.Record {
            public var shopApiArg: Shop.Zip
            public var shopApiTags: [String]?

            public init(shopApiArg: Shop.Zip, shopApiTags: [String]? = nil) {
                self.shopApiArg = shopApiArg
                self.shopApiTags = shopApiTags
            }
        }
    }

    extension ShopContracts.API.Zips.Download {
        public enum Reply {}
    }

    extension ShopContracts.API.Zips.Download.Reply {
        public struct CreateHeaders: Hashable, Sendable, HTTP.Header.Record {
            public var shopApiResult: Shop.Zip
            public var shopApiNote: ShopContracts.API.Zips.Download.Reply.CreateHeaders.Values.ShopAPINote?

            public init(shopApiResult: Shop.Zip, shopApiNote: ShopContracts.API.Zips.Download.Reply.CreateHeaders.Values.ShopAPINote? = nil) {
                self.shopApiResult = shopApiResult
                self.shopApiNote = shopApiNote
            }
        }
    }

    extension ShopContracts.API.Zips.Download.Structure {
        public typealias Offered = Interface::Interface.Offer<Interface::Interface.Empty<ShopContracts.API.Zips.Download>, Interface::Interface.Empty<ShopContracts.API.Zips.Download>>
    }

    extension ShopContracts.API.Zips.Download.Request.CreateQuery.FieldsValue {
        public init(rawValue: String) {
            self =
                switch rawValue {
                case "name": .name
                case "size": .size
                default: .other(rawValue)
                }
        }

        public var rawValue: String { description }

        public var description: String {
            switch self {
            case .name: "name"
            case .size: "size"
            case .other(let value): value
            }
        }
    }

    extension ShopContracts.API.Zips.Download.Request.CreateQuery {
        public enum FieldsValue: Hashable, Sendable, JSON.Coded, RawRepresentable, CustomStringConvertible {
            case name
            case size
            case other(String)
        }
    }

    extension ShopContracts.API.Zips.Download.Request.CreateHeaders {
        public static var names: [String] { ["Shop-API-Arg", "Shop-API-Tags"] }
        public static var lists: [String] { [] }
        public static var prefixes: [String] { [] }

        public init(values: Values, prefixed: [String: [String: String]]) {
            self.init(shopApiArg: values.shopApiArg.value, shopApiTags: values.shopApiTags?.value)
        }

        public var values: Values { .init(shopApiArg: .init(shopApiArg), shopApiTags: shopApiTags.map { .init($0) }) }

        public var prefixed: [String: [String: String]] { [:] }
    }

    extension ShopContracts.API.Zips.Download.Request.CreateHeaders {
        @Form(keys: .snake, arrays: .repeated)
        public struct Values: Hashable, Sendable, Form.Coded {
            @Named("Shop-API-Arg")
            public var shopApiArg: JSON.Text<Shop.Zip>
            @Named("Shop-API-Tags")
            public var shopApiTags: JSON.Text<[String]>?

            public init(shopApiArg: JSON.Text<Shop.Zip>, shopApiTags: JSON.Text<[String]>? = nil) {
                self.shopApiArg = shopApiArg
                self.shopApiTags = shopApiTags
            }
        }
    }

    extension ShopContracts.API.Zips.Download.Reply.CreateHeaders.Values {
        @Coded(keys: .snake, nulls: .omitted)
        public struct ShopAPINote: Hashable, Sendable, JSON.Coded {
            public var text: String

            public init(text: String) {
                self.text = text
            }
        }
    }

    extension ShopContracts.API.Zips.Download.Reply.CreateHeaders {
        public static var names: [String] { ["Shop-API-Result", "Shop-API-Note"] }
        public static var lists: [String] { [] }
        public static var prefixes: [String] { [] }

        public init(values: Values, prefixed: [String: [String: String]]) {
            self.init(shopApiResult: values.shopApiResult.value, shopApiNote: values.shopApiNote?.value)
        }

        public var values: Values { .init(shopApiResult: .init(shopApiResult), shopApiNote: shopApiNote.map { .init($0) }) }

        public var prefixed: [String: [String: String]] { [:] }
    }

    extension ShopContracts.API.Zips.Download.Reply.CreateHeaders {
        @Form(keys: .snake, arrays: .repeated)
        public struct Values: Hashable, Sendable, Form.Coded {
            @Named("Shop-API-Result")
            public var shopApiResult: JSON.Text<Shop.Zip>
            @Named("Shop-API-Note")
            public var shopApiNote: JSON.Text<ShopContracts.API.Zips.Download.Reply.CreateHeaders.Values.ShopAPINote>?

            public init(shopApiResult: JSON.Text<Shop.Zip>, shopApiNote: JSON.Text<ShopContracts.API.Zips.Download.Reply.CreateHeaders.Values.ShopAPINote>? = nil) {
                self.shopApiResult = shopApiResult
                self.shopApiNote = shopApiNote
            }
        }
    }
#endif
