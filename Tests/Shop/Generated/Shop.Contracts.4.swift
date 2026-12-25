#if Compiled
    public import HTTP
    public import HTTP_Router_Interface
    public import Interface
    public import Shop_Types

    extension Shop {
        @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct API: API.Interface, Sendable {
            public protocol Interface {
                var orders: Shop.API.Orders { get }
                var files: Shop.API.Files { get }
            }
        }
    }

    extension Shop.API: HTTP.Interface {}
#endif
