#if Compiled
    public import HTTP
    public import HTTP_Router_Interface
    public import Interface

    extension ShopContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Zips: Zips.Interface, Sendable {
            public protocol Interface {
                var download: ShopContracts.API.Zips.Download { get }
            }
        }
    }

    extension ShopContracts.API.Zips: HTTP.Interface {}

    extension ShopContracts.API.Zips.Structure {
        public typealias Offered = Interface::Interface.Offer<Interface::Interface.Empty<ShopContracts.API.Zips>, Interface::Interface.Empty<ShopContracts.API.Zips>>
    }
#endif
