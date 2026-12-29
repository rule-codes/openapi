#if Compiled
    public import HTTP
    public import HTTP_Router_Interface
    import IETF_RFC_9110
    public import Interface
    public import Shop_Types

    extension ShopContracts.API.Gates.Spare {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Open: Open.Interface, Sendable {
            public protocol Interface {
                func create() async throws(Shop.Failure)
            }
        }
    }

    extension ShopContracts.API.Gates.Spare.Open: HTTP.Interface {}

    extension ShopContracts.API.Gates.Spare.Open.Create: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "v1/gates/spare/open"
        }
    }
#endif
