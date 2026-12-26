#if Compiled
    public import Form
    public import Form_Macros
    public import HTTP
    import HTTP_Router_Form
    public import HTTP_Router_Interface
    import IETF_RFC_9110
    public import Interface
    public import Shop_Types

    extension ShopContracts.API.Gates {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Spare: Spare.Interface, Sendable {
            public protocol Interface {
                var open: ShopContracts.API.Gates.Spare.Open { get }
                func delete(_ query: ShopContracts.API.Gates.Spare.Request.DeleteQuery) async throws(Shop.Failure)
            }
        }
    }

    extension ShopContracts.API.Gates.Spare: HTTP.Interface {}

    extension ShopContracts.API.Gates.Spare.Delete: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .delete
            "v1/gates/spare"
            HTTP.Query.form(ShopContracts.API.Gates.Spare.Request.DeleteQuery.self).atLeast(1, "keys") { $0.keys?.count }
        }
    }

    extension ShopContracts.API.Gates.Spare {
        public enum Request {}
    }

    extension ShopContracts.API.Gates.Spare.Request {
        @Form(keys: .snake, arrays: .repeated)
        public struct DeleteQuery: Hashable, Sendable, Form.Coded {
            public var keys: [String]?

            public init(keys: [String]? = nil) {
                self.keys = keys
            }
        }
    }
#endif
