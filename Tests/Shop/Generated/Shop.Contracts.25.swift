#if Compiled
    import Coder_Macros
    public import Form
    public import Form_Macros
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Form
    public import HTTP_Router_Interface
    public import HTTP_Router_JSON
    import IETF_RFC_9110
    public import Interface
    public import JSON
    public import JSON_Macros
    public import Shop_Types

    extension ShopContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Receipts: Receipts.Interface, Sendable {
            public protocol Interface {
                func create(_ headers: ShopContracts.API.Receipts.Request.CreateHeaders, _ request: ShopContracts.API.Receipts.Request.Create) async throws(Shop.Failure) -> Shop.Answer
            }
        }
    }

    extension ShopContracts.API.Receipts: HTTP.Interface {}

    extension ShopContracts.API.Receipts.Create: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "v1/receipts"
            HTTP.Header.record(ShopContracts.API.Receipts.Request.CreateHeaders.self)
            HTTP.Body.json(ShopContracts.API.Receipts.Request.Create.self)
            HTTP.Header.Exact<HTTP.Router.Request>(.init(unchecked: "x-amz-signing-name"), .init(unchecked: "files"))
            HTTP.Target.Host("{x-account}.files.{region}.shop.example", from: "api.{region}.shop.example")
        }
    }

    extension ShopContracts.API.Receipts {
        public enum Request {}
    }

    extension ShopContracts.API.Receipts.Request {
        public struct CreateHeaders: Hashable, Sendable, HTTP.Header.Record {
            public var xAccount: String

            public init(xAccount: String) {
                self.xAccount = xAccount
            }
        }
    }

    extension ShopContracts.API.Receipts.Request {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Create: Hashable, Sendable, JSON.Coded {
            public var text: String
            public var done: Bool?

            public init(text: String, done: Bool? = nil) {
                self.text = text
                self.done = done
            }
        }
    }

    extension ShopContracts.API.Receipts.Request.CreateHeaders {
        public static var names: [String] { ["X-Account"] }
        public static var lists: [String] { [] }
        public static var prefixes: [String] { [] }

        public init(values: Values, prefixed: [String: [String: String]]) {
            self.init(xAccount: values.xAccount)
        }

        public var values: Values { .init(xAccount: xAccount) }

        public var prefixed: [String: [String: String]] { [:] }
    }

    extension ShopContracts.API.Receipts.Request.CreateHeaders {
        @Form(keys: .snake, arrays: .repeated)
        public struct Values: Hashable, Sendable, Form.Coded {
            @Named("X-Account")
            public var xAccount: String

            public init(xAccount: String) {
                self.xAccount = xAccount
            }
        }
    }
#endif
