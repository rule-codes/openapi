#if Compiled
    public import Byte
    public import Form
    public import Form_Macros
    public import HTTP
    public import HTTP_Router
    import HTTP_Router_Form
    public import HTTP_Router_Interface
    import HTTP_Router_JSON
    public import HTTP_Router_Multipart
    import IETF_RFC_9110
    public import Interface
    public import JSON
    public import JSON_Macros
    public import Shop_Types

    extension ShopContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Imports: Imports.Interface, Sendable {
            public protocol Interface {
                func createNDJSON(_ query: ShopContracts.API.Imports.Request.CreateNDJSONQuery, _ request: [Byte]) async throws(Shop.Failure)
                func createCSV(_ query: ShopContracts.API.Imports.Request.CreateCSVQuery, _ request: [Byte]) async throws(Shop.Failure)
                func create(_ query: ShopContracts.API.Imports.Request.CreateQuery, _ request: [ShopContracts.API.Imports.Request.CreateBody]) async throws(Shop.Failure)
                func createMultipart(_ query: ShopContracts.API.Imports.Request.CreateMultipartQuery, _ request: ShopContracts.API.Imports.Request.CreateMultipart) async throws(Shop.Failure)
            }
        }
    }

    extension ShopContracts.API.Imports: HTTP.Interface {}

    extension ShopContracts.API.Imports.CreateNDJSON: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "v1/imports"
            HTTP.Header.Exact<HTTP.Router.Request>(.init(unchecked: "Content-Type"), .init(unchecked: "application/x-ndjson"))
            HTTP.Query.form(ShopContracts.API.Imports.Request.CreateNDJSONQuery.self)
            HTTP.Body.Coded(HTTP.Body.Octets(type: "application", subtype: "x-ndjson"))
        }
    }

    extension ShopContracts.API.Imports.CreateCSV: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "v1/imports"
            HTTP.Header.Exact<HTTP.Router.Request>(.init(unchecked: "Content-Type"), .init(unchecked: "text/csv"))
            HTTP.Query.form(ShopContracts.API.Imports.Request.CreateCSVQuery.self)
            HTTP.Body.Coded(HTTP.Body.Octets(type: "text", subtype: "csv"))
        }
    }

    extension ShopContracts.API.Imports.Create: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "v1/imports"
            HTTP.Query.form(ShopContracts.API.Imports.Request.CreateQuery.self)
            HTTP.Body.json([ShopContracts.API.Imports.Request.CreateBody].self)
        }
    }

    extension ShopContracts.API.Imports.CreateMultipart: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "v1/imports"
            HTTP.Query.form(ShopContracts.API.Imports.Request.CreateMultipartQuery.self)
            HTTP.Body.multipart(ShopContracts.API.Imports.Request.CreateMultipart.self)
        }
    }

    extension ShopContracts.API.Imports {
        public enum Request {}
    }

    extension ShopContracts.API.Imports.Request {
        @Form(keys: .snake, arrays: .repeated)
        public struct CreateNDJSONQuery: Hashable, Sendable, Form.Coded {
            public var dryRun: Bool?

            public init(dryRun: Bool? = nil) {
                self.dryRun = dryRun
            }
        }
    }

    extension ShopContracts.API.Imports.Request {
        @Form(keys: .snake, arrays: .repeated)
        public struct CreateCSVQuery: Hashable, Sendable, Form.Coded {
            public var delimiter: String?
            public var dryRun: Bool?

            public init(delimiter: String? = nil, dryRun: Bool? = nil) {
                self.delimiter = delimiter
                self.dryRun = dryRun
            }
        }
    }

    extension ShopContracts.API.Imports.Request {
        @Form(keys: .snake, arrays: .repeated)
        public struct CreateQuery: Hashable, Sendable, Form.Coded {
            public var dryRun: Bool?

            public init(dryRun: Bool? = nil) {
                self.dryRun = dryRun
            }
        }
    }

    extension ShopContracts.API.Imports.Request {
        @Coded(keys: .snake, nulls: .omitted)
        public struct CreateBody: Hashable, Sendable, JSON.Coded {
            public var id: String

            public init(id: String) {
                self.id = id
            }
        }
    }

    extension ShopContracts.API.Imports.Request {
        @Form(keys: .snake, arrays: .repeated)
        public struct CreateMultipartQuery: Hashable, Sendable, Form.Coded {
            public var dryRun: Bool?

            public init(dryRun: Bool? = nil) {
                self.dryRun = dryRun
            }
        }
    }

    extension ShopContracts.API.Imports.Request {
        public struct CreateMultipart: Hashable, Sendable, HTTP.Body.Multipart.Upload {
            public var file: HTTP.Body.Multipart.File

            public init(file: HTTP.Body.Multipart.File) {
                self.file = file
            }
        }
    }

    extension ShopContracts.API.Imports.Structure {
        public typealias Offered = Interface::Interface.Offer<
            Interface::Interface.Cons<ShopContracts.API.Imports.Create, Interface::Interface.Empty<ShopContracts.API.Imports>>,
            Interface::Interface.Empty<ShopContracts.API.Imports>
        >
    }

    extension ShopContracts.API.Imports.Request.CreateMultipart {
        public init?(values: Values, files: [String: [HTTP.Body.Multipart.File]]) {
            guard let file = files["file"]?.first else { return nil }
            self.init(file: file)
        }

        public var values: Values { .init() }

        public var files: [String: [HTTP.Body.Multipart.File]] {
            var parts: [String: [HTTP.Body.Multipart.File]] = [:]
            parts["file"] = [file]
            return parts
        }
    }

    extension ShopContracts.API.Imports.Request.CreateMultipart {
        @Form(keys: .snake, arrays: .repeated)
        public struct Values: Hashable, Sendable, Form.Coded {

            public init() {
            }
        }
    }
#endif
