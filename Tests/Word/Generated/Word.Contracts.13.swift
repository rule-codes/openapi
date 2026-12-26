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

    extension WordContracts.API.Areas {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct CoproductValue: CoproductValue.Interface, Swift.Sendable {
            public protocol Interface {
                func get(_ query: WordContracts.API.Areas.CoproductValue.Request.GetQuery) async throws(Word.Failure) -> Word.Holder
            }
        }
    }

    extension WordContracts.API.Areas.CoproductValue: HTTP::HTTP.Interface {}

    extension WordContracts.API.Areas.CoproductValue.Get: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .get
            "areas/coproduct"
            HTTP::HTTP.Query.form(WordContracts.API.Areas.CoproductValue.Request.GetQuery.self)
        }
    }

    extension WordContracts.API.Areas.CoproductValue {
        public enum Request {}
    }

    extension WordContracts.API.Areas.CoproductValue.Request {
        @Form_Macros::Form(keys: .snake, arrays: .repeated)
        public struct GetQuery: Swift.Hashable, Swift.Sendable, Form::Form.Coded {
            public var `self`: Swift.String?
            public var `init`: WordContracts.API.Areas.CoproductValue.Request.GetQuery.Init?

            public init(self _self: Swift.String? = nil, init: WordContracts.API.Areas.CoproductValue.Request.GetQuery.Init? = nil) {
                self.`self` = _self
                self.`init` = `init`
            }
        }
    }

    extension WordContracts.API.Areas.CoproductValue.Request.GetQuery.Init {
        public var description: Swift.String { rawValue }
    }

    extension WordContracts.API.Areas.CoproductValue.Request.GetQuery {
        public enum Init: Swift.String, Swift.Hashable, Swift.Sendable, Form::Form.Coded, CustomStringConvertible {
            case `self`
            case `init`
        }
    }
#endif
