#if Compiled
    public import HTTP
    public import HTTP_Router_Interface
    import IETF_RFC_9110
    public import Interface
    public import Shop_Types

    extension ShopContracts.API.Gates {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Spare: Spare.Interface, Sendable {
            public protocol Interface {
                var open: ShopContracts.API.Gates.Spare.Open { get }
                func delete() async throws(Shop.Failure)
            }
        }
    }

    extension ShopContracts.API.Gates.Spare: HTTP.Interface {}

    extension ShopContracts.API.Gates.Spare.Delete: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .delete
            "v1/gates/spare"
        }
    }
#endif
