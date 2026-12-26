#if Compiled
    public import HTTP
    import HTTP_Router_Form
    public import HTTP_Router_Interface
    public import HTTP_Router_JSON
    import IETF_RFC_9110
    public import Interface
    public import JSON
    public import Word_Types

    extension WordContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Flows: Flows.Interface, Swift.Sendable {
            public protocol Interface {
                func get(flowId: Word.FlowIdForm) async throws(Word.Failure) -> Swift.String
            }
        }
    }

    extension WordContracts.API.Flows: HTTP::HTTP.Interface {}

    extension WordContracts.API.Flows.Get: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .get
            "flows"
            HTTP::HTTP.Segment.form(Word.FlowIdForm.self)
        }
    }
#endif
