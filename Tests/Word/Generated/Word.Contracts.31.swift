#if Compiled
    public import Form
    public import Form_Macros
    public import HTTP
    import HTTP_Router_Form
    public import HTTP_Router_Interface
    public import HTTP_Router_JSON
    import IETF_RFC_9110
    public import Interface
    import JSON
    public import Word_Types

    extension WordContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Filters: Filters.Interface, Swift.Sendable {
            public protocol Interface {
                func create(_ request: WordContracts.API.Filters.Request.Create) async throws(Word.Failure) -> Word.Record
            }
        }
    }

    extension WordContracts.API.Filters: HTTP::HTTP.Interface {}

    extension WordContracts.API.Filters.Create: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "filters"
            HTTP::HTTP.Body.form(WordContracts.API.Filters.Request.Create.self)
        }
    }

    extension WordContracts.API.Filters {
        public enum Request {}
    }

    extension WordContracts.API.Filters.Request {
        @Form_Macros::Form(keys: .snake, arrays: .repeated)
        public struct Create: Swift.Hashable, Swift.Sendable, Form::Form.Coded {
            public var filter: Word.FilterForm?
            public var `init`: Swift.String?

            public init(filter: Word.FilterForm? = nil, init: Swift.String? = nil) {
                self.filter = filter
                self.`init` = `init`
            }
        }
    }
#endif
