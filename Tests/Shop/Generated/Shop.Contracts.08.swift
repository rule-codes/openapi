#if Compiled
    public import Async_Sequence
    public import Form
    public import Form_Macros
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Interface
    public import HTTP_Router_JSON
    public import HTTP_Router_Multipart
    public import HTTP_Router_Reply
    public import HTTP_Router_Stream
    import IETF_RFC_9110
    public import Interface
    public import JSON
    public import JSON_Macros
    public import Shop_Types

    extension ShopContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Files: Files.Interface, Sendable {
            public protocol Interface {
                var content: ShopContracts.API.Files.Content { get }
                func create(_ request: ShopContracts.API.Files.Request.Create) async throws(Shop.Failure) -> Shop.Attachment
                func transcriptStream(fileId: String, _ request: ShopContracts.API.Files.Request.Transcript) async throws(Shop.Failure) -> Async.Sequence.Witness<Shop.Answer, Shop.Failure>
                func transcript(fileId: String, _ request: ShopContracts.API.Files.Request.Transcript) async throws(Shop.Failure) -> String
            }
        }
    }

    extension ShopContracts.API.Files: HTTP.Interface {}

    extension ShopContracts.API.Files.Create: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "v1/files"
            HTTP.Body.multipart(ShopContracts.API.Files.Request.Create.self)
        }
    }

    extension ShopContracts.API.Files.Transcript: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "v1/files"
            \.fileId
            "transcript"
            HTTP.Body.multipart(ShopContracts.API.Files.Request.Transcript.self, marking: "stream", as: "false")
        }

        public static var reply: HTTP.Reply.Answer<HTTP.Reply.Text, Shop.Failure.Refusal> {
            .init(HTTP.Reply.Text(), or: Shop.Failure.refusal)
        }
    }

    extension ShopContracts.API.Files.TranscriptStream: HTTP.Streaming {
        public typealias Part = Shop.Answer

        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "v1/files"
            \.fileId
            "transcript"
            HTTP.Header.Exact<HTTP.Router.Request>(.accept, .init(unchecked: "text/event-stream"))
            HTTP.Body.multipart(ShopContracts.API.Files.Request.Transcript.self, marking: "stream", as: "true")
        }

        public static var stream: HTTP.Reply.Stream { .init(.events) }
    }

    extension ShopContracts.API.Files {
        public enum Request {}
    }

    extension ShopContracts.API.Files.Request {
        public struct Create: Hashable, Sendable, HTTP.Body.Multipart.Upload {
            public var file: HTTP.Body.Multipart.File
            public var purpose: String
            public var meta: Shop.Encoded<ShopContracts.API.Files.Request.Create.Values.Meta>?

            public init(file: HTTP.Body.Multipart.File, purpose: String, meta: Shop.Encoded<ShopContracts.API.Files.Request.Create.Values.Meta>? = nil) {
                self.file = file
                self.purpose = purpose
                self.meta = meta
            }
        }
    }

    extension ShopContracts.API.Files.Request {
        public struct Transcript: Hashable, Sendable, HTTP.Body.Multipart.Upload {
            public var file: HTTP.Body.Multipart.File
            public var language: String?

            public init(file: HTTP.Body.Multipart.File, language: String? = nil) {
                self.file = file
                self.language = language
            }
        }
    }

    extension ShopContracts.API.Files.Structure {
        public typealias Offered = Interface::Interface.Offer<Interface::Interface.Empty<ShopContracts.API.Files>, Interface::Interface.Empty<ShopContracts.API.Files>>
    }

    extension ShopContracts.API.Files.Request.Create.Values {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Meta: Hashable, Sendable, JSON.Coded {
            public var note: String?

            public init(note: String? = nil) {
                self.note = note
            }
        }
    }

    extension ShopContracts.API.Files.Request.Create {
        public init?(values: Values, files: [String: [HTTP.Body.Multipart.File]]) {
            guard let file = files["file"]?.first else { return nil }
            self.init(file: file, purpose: values.purpose, meta: values.meta)
        }

        public var values: Values { .init(purpose: purpose, meta: meta) }

        public var files: [String: [HTTP.Body.Multipart.File]] {
            var parts: [String: [HTTP.Body.Multipart.File]] = [:]
            parts["file"] = [file]
            return parts
        }

        public static var contentTypes: [String: String] { ["meta": "application/json"] }
    }

    extension ShopContracts.API.Files.Request.Create {
        @Form(keys: .snake, arrays: .repeated)
        public struct Values: Hashable, Sendable, Form.Coded {
            public var purpose: String
            public var meta: Shop.Encoded<ShopContracts.API.Files.Request.Create.Values.Meta>?

            public init(purpose: String, meta: Shop.Encoded<ShopContracts.API.Files.Request.Create.Values.Meta>? = nil) {
                self.purpose = purpose
                self.meta = meta
            }
        }
    }

    extension ShopContracts.API.Files.Request.Transcript {
        public init?(values: Values, files: [String: [HTTP.Body.Multipart.File]]) {
            guard let file = files["file"]?.first else { return nil }
            self.init(file: file, language: values.language)
        }

        public var values: Values { .init(language: language) }

        public var files: [String: [HTTP.Body.Multipart.File]] {
            var parts: [String: [HTTP.Body.Multipart.File]] = [:]
            parts["file"] = [file]
            return parts
        }
    }

    extension ShopContracts.API.Files.Request.Transcript {
        @Form(keys: .snake, arrays: .repeated)
        public struct Values: Hashable, Sendable, Form.Coded {
            public var language: String?

            public init(language: String? = nil) {
                self.language = language
            }
        }
    }
#endif
