#if Compiled
    public import HTTP
    public import HTTP_Router_Interface
    public import HTTP_Router_JSON
    import IETF_RFC_9110
    public import Interface
    public import JSON
    public import Word_Types

    extension WordContracts.API.Run.Go {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Steps: Steps.Interface, Swift.Sendable {
            public protocol Interface {
                func get(id: Swift.String) async throws(Word.Failure) -> Swift.String
            }
        }
    }

    extension WordContracts.API.Run.Go.Steps: HTTP::HTTP.Interface {}

    extension WordContracts.API.Run.Go.Steps.Get: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .get
            "run"
            \.id
            "go/steps"
        }
    }
#endif
