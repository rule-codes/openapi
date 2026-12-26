#if Compiled
    public import Form
    public import Form_Macros
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Interface
    public import HTTP_Router_JSON
    public import HTTP_Router_Multipart
    import IETF_RFC_9110
    public import Interface
    import JSON
    public import Word_Types

    extension WordContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Files: Files.Interface, Swift.Sendable {
            public protocol Interface {
                func create(_ request: WordContracts.API.Files.Request.Create) async throws(Word.Failure) -> Word.Record
            }
        }
    }

    extension WordContracts.API.Files: HTTP::HTTP.Interface {}

    extension WordContracts.API.Files.Create: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "files"
            HTTP::HTTP.Body.multipart(WordContracts.API.Files.Request.Create.self)
        }
    }

    extension WordContracts.API.Files {
        public enum Request {}
    }

    extension WordContracts.API.Files.Request {
        public struct Create: Swift.Hashable, Swift.Sendable, HTTP::HTTP.Body.Multipart.Upload {
            public var `self`: HTTP::HTTP.Body.Multipart.File
            public var `init`: Swift.String
            public var `default`: Swift.String?

            public init(self _self: HTTP::HTTP.Body.Multipart.File, init: Swift.String, default: Swift.String? = nil) {
                self.`self` = _self
                self.`init` = `init`
                self.`default` = `default`
            }
        }
    }

    extension WordContracts.API.Files.Request.Create {
        public init?(values: Values, files: [Swift.String: [HTTP::HTTP.Body.Multipart.File]]) {
            guard let _self = files["self"]?.first else { return nil }
            self.init(self: _self, init: values.`init`, default: values.`default`)
        }

        public var values: Values { .init(init: `init`, default: `default`) }

        public var files: [Swift.String: [HTTP::HTTP.Body.Multipart.File]] {
            var parts: [Swift.String: [HTTP::HTTP.Body.Multipart.File]] = [:]
            parts["self"] = [self.`self`]
            return parts
        }
    }

    extension WordContracts.API.Files.Request.Create {
        @Form_Macros::Form(keys: .snake, arrays: .repeated)
        public struct Values: Swift.Hashable, Swift.Sendable, Form::Form.Coded {
            public var `init`: Swift.String
            public var `default`: Swift.String?

            public init(init: Swift.String, default: Swift.String? = nil) {
                self.`init` = `init`
                self.`default` = `default`
            }
        }
    }
#endif
