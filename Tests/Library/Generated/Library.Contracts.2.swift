#if Compiled
    public import HTTP
    public import HTTP_Router_Interface
    public import Interface

    extension LibraryContracts {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct API: API.Interface, Sendable {
            public protocol Interface {
                var graphql: LibraryContracts.API.Graphql { get }
            }
        }
    }

    extension LibraryContracts.API: HTTP.Interface {}
#endif
