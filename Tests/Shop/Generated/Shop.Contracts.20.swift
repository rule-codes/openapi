#if Compiled
    public import HTTP
    public import HTTP_Router_Interface
    import IETF_RFC_9110
    public import Interface
    public import Shop_Types

    extension ShopContracts.API.Gates {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct All: All.Interface, Sendable {
            public protocol Interface {
                func create() async throws(Shop.Failure)
            }
        }
    }

    extension ShopContracts.API.Gates.All: HTTP.Interface {}

    extension ShopContracts.API.Gates.All.Create: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "v1/gates/all"
        }
    }
#endif
