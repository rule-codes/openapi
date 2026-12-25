#if Compiled
    public import Coder
    public import Form
    public import Form_IETF_RFC_4122
    public import Form_Macros
    public import HTTP
    import HTTP_Router
    import HTTP_Router_Form
    public import HTTP_Router_Interface
    import IETF_RFC_9110
    public import IETF_RFC_9562
    public import Interface
    public import Shop_Types

    extension ShopContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Status: Status.Interface, Sendable {
            public protocol Interface {
                func get(_ query: ShopContracts.API.Status.Request.GetQuery) async throws(Shop.Failure)
            }
        }
    }

    extension ShopContracts.API.Status: HTTP.Interface {}

    extension ShopContracts.API.Status.Get: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .get
            "v1/status"
            HTTP.Segment("")
            HTTP.Query.form(ShopContracts.API.Status.Request.GetQuery.self)
        }
    }

    extension ShopContracts.API.Status {
        public enum Request {}
    }

    extension ShopContracts.API.Status.Request {
        @Form(keys: .snake, arrays: .repeated)
        public struct GetQuery: Hashable, Sendable, Form.Coded {
            public var ids: Shop.Joined<Coder::Coder.Text<IETF.RFC.`9562`.UUID>>?

            public init(ids: Shop.Joined<Coder::Coder.Text<IETF.RFC.`9562`.UUID>>? = nil) {
                self.ids = ids
            }
        }
    }
#endif
