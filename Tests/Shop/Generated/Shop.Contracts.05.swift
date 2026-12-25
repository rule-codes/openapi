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
    public import Shop_Types

    extension ShopContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Files: Files.Interface, Sendable {
            public protocol Interface {
                var content: ShopContracts.API.Files.Content { get }
                func create(_ request: ShopContracts.API.Files.Request.Create) async throws(Shop.Failure) -> Shop.Attachment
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

    extension ShopContracts.API.Files {
        public enum Request {}
    }

    extension ShopContracts.API.Files.Request {
        public struct Create: Hashable, Sendable, HTTP.Body.Multipart.Upload {
            public var file: HTTP.Body.Multipart.File
            public var purpose: String

            public init(file: HTTP.Body.Multipart.File, purpose: String) {
                self.file = file
                self.purpose = purpose
            }
        }
    }

    extension ShopContracts.API.Files.Request.Create {
        public init?(values: Values, files: [String: [HTTP.Body.Multipart.File]]) {
            guard let file = files["file"]?.first else { return nil }
            self.init(file: file, purpose: values.purpose)
        }

        public var values: Values { .init(purpose: purpose) }

        public var files: [String: [HTTP.Body.Multipart.File]] {
            var parts: [String: [HTTP.Body.Multipart.File]] = [:]
            parts["file"] = [file]
            return parts
        }
    }

    extension ShopContracts.API.Files.Request.Create {
        @Form(keys: .snake, arrays: .repeated)
        public struct Values: Hashable, Sendable, Form.Coded {
            public var purpose: String

            public init(purpose: String) {
                self.purpose = purpose
            }
        }
    }
#endif
