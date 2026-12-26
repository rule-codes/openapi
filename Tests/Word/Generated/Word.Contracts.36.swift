#if Compiled
    public import HTTP
    public import HTTP_Router_Interface
    public import Interface

    extension WordContracts {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct API: API.Interface, Swift.Sendable {
            public protocol Interface {
                var on: WordContracts.API.On { get }
                var areas: WordContracts.API.Areas { get }
                var run: WordContracts.API.Run { get }
                var filters: WordContracts.API.Filters { get }
                var elements: WordContracts.API.Elements { get }
                var files: WordContracts.API.Files { get }
                var points: WordContracts.API.Points { get }
                var flows: WordContracts.API.Flows { get }
            }
        }
    }

    extension WordContracts.API: HTTP::HTTP.Interface {}
#endif
