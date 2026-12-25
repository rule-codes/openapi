#if Compiled
    import Coder_Macros
    public import Form
    public import Form_Macros
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Form
    public import HTTP_Router_Interface
    public import HTTP_Router_JSON
    import IETF_RFC_9110
    public import Interface
    public import JSON
    public import JSON_Macros
    public import Shop_Types

    extension ShopContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Counters: Counters.Interface, Sendable {
            public protocol Interface {
                func update(
                    counterId: UInt64,
                    _ query: ShopContracts.API.Counters.Request.UpdateQuery,
                    _ headers: ShopContracts.API.Counters.Request.UpdateHeaders,
                    _ request: ShopContracts.API.Counters.Request.Update
                ) async throws(Shop.Failure) -> Shop.Counter
            }
        }
    }

    extension ShopContracts.API.Counters: HTTP.Interface {}

    extension ShopContracts.API.Counters.Update: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "v1/counters"
            \.counterId
            HTTP.Query.form(ShopContracts.API.Counters.Request.UpdateQuery.self)
            HTTP.Header.record(ShopContracts.API.Counters.Request.UpdateHeaders.self)
            HTTP.Body.json(ShopContracts.API.Counters.Request.Update.self)
        }
    }

    extension ShopContracts.API.Counters {
        public enum Request {}
    }

    extension ShopContracts.API.Counters.Request {
        @Form(keys: .snake, arrays: .repeated)
        public struct UpdateQuery: Hashable, Sendable, Form.Coded {
            public var since: UInt64?

            public init(since: UInt64? = nil) {
                self.since = since
            }
        }
    }

    extension ShopContracts.API.Counters.Request {
        public struct UpdateHeaders: Hashable, Sendable, HTTP.Header.Record {
            public var xShard: UInt32?

            public init(xShard: UInt32? = nil) {
                self.xShard = xShard
            }
        }
    }

    extension ShopContracts.API.Counters.Request {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Update: Hashable, Sendable, JSON.Coded {
            public var value: UInt64
            public var small: Int32?
            public var many: UInt32?
            public var size: UInt?
            public var steps: [UInt64]?
            public var status: ShopContracts.API.Counters.Request.Update.Status?

            public init(value: UInt64, small: Int32? = nil, many: UInt32? = nil, size: UInt? = nil, steps: [UInt64]? = nil, status: ShopContracts.API.Counters.Request.Update.Status? = nil) {
                self.value = value
                self.small = small
                self.many = many
                self.size = size
                self.steps = steps
                self.status = status
            }
        }
    }

    extension ShopContracts.API.Counters.Request.UpdateHeaders {
        public static var names: [String] { ["x-shard"] }
        public static var lists: [String] { [] }
        public static var prefixes: [String] { [] }

        public init(values: Values, prefixed: [String: [String: String]]) {
            self.init(xShard: values.xShard)
        }

        public var values: Values { .init(xShard: xShard) }

        public var prefixed: [String: [String: String]] { [:] }
    }

    extension ShopContracts.API.Counters.Request.UpdateHeaders {
        @Form(keys: .snake, arrays: .repeated)
        public struct Values: Hashable, Sendable, Form.Coded {
            @Named("x-shard")
            public var xShard: UInt32?

            public init(xShard: UInt32? = nil) {
                self.xShard = xShard
            }
        }
    }

    extension ShopContracts.API.Counters.Request.Update.Status {
        public init(rawValue: String) {
            self =
                switch rawValue {
                case "PENDING": .pendingValue
                case "pending": .pending
                case "IN_PROGRESS": .inProgress
                default: .other(rawValue)
                }
        }

        public var rawValue: String { description }

        public var description: String {
            switch self {
            case .pendingValue: "PENDING"
            case .pending: "pending"
            case .inProgress: "IN_PROGRESS"
            case .other(let value): value
            }
        }
    }

    extension ShopContracts.API.Counters.Request.Update {
        public enum Status: Hashable, Sendable, JSON.Coded, RawRepresentable, CustomStringConvertible {
            case pendingValue
            case pending
            case inProgress
            case other(String)
        }
    }
#endif
