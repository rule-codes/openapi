#if Compiled
    public import HTTP
    public import HTTP_Router_Interface
    public import Interface

    extension WordContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Run: Run.Interface, Swift.Sendable {
            public protocol Interface {
                var go: WordContracts.API.Run.Go { get }
            }
        }
    }

    extension WordContracts.API.Run: HTTP::HTTP.Interface {}
#endif
