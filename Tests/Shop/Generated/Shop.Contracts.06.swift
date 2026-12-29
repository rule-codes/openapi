#if Compiled
    public import Form
    public import Form_Macros
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Interface
    public import HTTP_Router_Multipart
    import IETF_RFC_9110
    public import Interface
    public import Shop_Types

    extension ShopContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Labels: Labels.Interface, Sendable {
            public protocol Interface {
                func create(_ request: ShopContracts.API.Labels.Request.Create) async throws(Shop.Failure)
            }
        }
    }

    extension ShopContracts.API.Labels: HTTP.Interface {}

    extension ShopContracts.API.Labels.Create: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "v1/labels"
            HTTP.Body.multipart(ShopContracts.API.Labels.Request.Create.self)
        }
    }

    extension ShopContracts.API.Labels {
        public enum Request {}
    }

    extension ShopContracts.API.Labels.Request {
        public struct Create: Hashable, Sendable, HTTP.Body.Multipart.Upload {
            public var title: String

            public init(title: String) {
                self.title = title
            }
        }
    }

    extension ShopContracts.API.Labels.Request.Create {
        public init?(values: Values, files: [String: [HTTP.Body.Multipart.File]]) {
            self.init(title: values.title)
        }

        public var values: Values { .init(title: title) }

        public var files: [String: [HTTP.Body.Multipart.File]] {
            [:]
        }
    }

    extension ShopContracts.API.Labels.Request.Create {
        @Form(keys: .snake, arrays: .repeated)
        public struct Values: Hashable, Sendable, Form.Coded {
            public var title: String

            public init(title: String) {
                self.title = title
            }
        }
    }
#endif
