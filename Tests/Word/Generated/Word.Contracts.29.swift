#if Compiled
    public import HTTP
    public import HTTP_Router_Interface
    public import HTTP_Router_JSON
    import IETF_RFC_9110
    public import Interface
    public import JSON
    public import Word_Types

    extension WordContracts.API.Run {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Go: Go.Interface, Swift.Sendable {
            public protocol Interface {
                var inputValue: WordContracts.API.Run.Go.InputValue { get }
                var steps: WordContracts.API.Run.Go.Steps { get }
                func callAsFunction(id: Swift.String) async throws(Word.Failure) -> Swift.String
            }
        }
    }

    extension WordContracts.API.Run.Go: HTTP::HTTP.Interface {}

    extension WordContracts.API.Run.Go.Run: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "run"
            \.id
            "go"
        }
    }
#endif
