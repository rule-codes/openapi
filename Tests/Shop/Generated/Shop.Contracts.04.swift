#if Compiled
    public import HTTP
    import HTTP_Router
    public import HTTP_Router_Interface
    import IETF_RFC_9110
    public import Interface
    public import Shop_Types

    extension ShopContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Status: Status.Interface, Sendable {
            public protocol Interface {
                func get() async throws(Shop.Failure)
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
        }
    }
#endif
