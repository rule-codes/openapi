#if Compiled
    public import Coder
    import Coder_Macros
    public import Form
    public import Form_Macros
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Form
    public import HTTP_Router_Interface
    public import HTTP_Router_JSON
    public import HTTP_Router_Reply
    import IETF_RFC_10008
    public import IETF_RFC_9110
    public import Interface
    public import JSON
    public import JSON_Macros
    public import Shop_Types

    extension ShopContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Orders: Orders.Interface, Sendable {
            public protocol Interface {
                var notes: ShopContracts.API.Orders.Notes { get }
                var progress: ShopContracts.API.Orders.Progress { get }
                func list(_ query: ShopContracts.API.Orders.Request.ListQuery) async throws(Shop.Failure) -> [Shop.Order]
                func create(
                    _ headers: ShopContracts.API.Orders.Request.CreateHeaders,
                    _ request: ShopContracts.API.Orders.Request.Create
                ) async throws(Shop.Failure) -> HTTP.Reply.Message<ShopContracts.API.Orders.Reply.CreateHeaders, ShopContracts.API.Orders.Reply.CreateReply>
                func query(_ request: String) async throws(Shop.Failure) -> Shop.Order
                func update(orderId: String, _ request: ShopContracts.API.Orders.Request.Update) async throws(Shop.Failure) -> Shop.Event
            }
        }
    }

    extension ShopContracts.API.Orders: HTTP.Interface {}

    extension ShopContracts.API.Orders.List: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .get
            "v1/orders"
            HTTP.Query.form(ShopContracts.API.Orders.Request.ListQuery.self)
        }
    }

    extension ShopContracts.API.Orders.Create: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "v1/orders"
            HTTP.Header.record(ShopContracts.API.Orders.Request.CreateHeaders.self)
            HTTP.Body.json(ShopContracts.API.Orders.Request.Create.self)
        }

        public static var reply:
            HTTP.Reply.Answer<
                HTTP.Reply.Parts<HTTP.Header.Form<HTTP.Router.Response, ShopContracts.API.Orders.Reply.CreateHeaders>, HTTP.Reply.Cases<ShopContracts.API.Orders.Reply.CreateReply>>,
                Shop.Failure.Refusal
            >
        {
            .init(HTTP.Reply.Parts(HTTP.Header.reply(ShopContracts.API.Orders.Reply.CreateHeaders.self), ShopContracts.API.Orders.Reply.CreateReply.coder), or: Shop.Failure.refusal)
        }
    }

    extension ShopContracts.API.Orders.Query: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .query
            "v1/orders"
            HTTP.Body.Coded(HTTP.Body.Text())
        }
    }

    extension ShopContracts.API.Orders.Update: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "v1/orders"
            \.orderId
            HTTP.Body.form(ShopContracts.API.Orders.Request.Update.self)
        }
    }

    extension ShopContracts.API.Orders {
        public enum Request {}
    }

    extension ShopContracts.API.Orders.Request {
        @Form(keys: .snake)
        public struct ListQuery: Hashable, Sendable, Form.Coded {
            public var state: ShopContracts.API.Orders.Request.ListQuery.State?
            public var tags: Shop.Joined<String>?
            public var filter: Shop.FilterIndexedForm?

            public init(state: ShopContracts.API.Orders.Request.ListQuery.State? = nil, tags: Shop.Joined<String>? = nil, filter: Shop.FilterIndexedForm? = nil) {
                self.state = state
                self.tags = tags
                self.filter = filter
            }
        }
    }

    extension ShopContracts.API.Orders.Request {
        public struct CreateHeaders: Hashable, Sendable, HTTP.Header.Record {
            public var idempotencyKey: String
            public var xLabel: [String: String]

            public init(idempotencyKey: String, xLabel: [String: String] = [:]) {
                self.idempotencyKey = idempotencyKey
                self.xLabel = xLabel
            }
        }
    }

    extension ShopContracts.API.Orders.Request {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Create: Hashable, Sendable, JSON.Coded {
            public let object: ShopContracts.API.Orders.Request.Create.Object
            public var id: String
            public var state: ShopContracts.API.Orders.Request.Create.State?
            public var buyer: Shop.Expandable<Shop.Buyer>?
            public var replaces: Shop.Order?
            public var attachments: [Shop.Attachment]?

            public init(
                id: String,
                state: ShopContracts.API.Orders.Request.Create.State? = nil,
                buyer: Shop.Expandable<Shop.Buyer>? = nil,
                replaces: Shop.Order? = nil,
                attachments: [Shop.Attachment]? = nil
            ) {
                self.id = id
                self.state = state
                self.buyer = buyer
                self.replaces = replaces
                self.attachments = attachments
                self.object = .order
            }

            private init(
                object: ShopContracts.API.Orders.Request.Create.Object,
                id: String,
                state: ShopContracts.API.Orders.Request.Create.State?,
                buyer: Shop.Expandable<Shop.Buyer>?,
                replaces: Shop.Order?,
                attachments: [Shop.Attachment]?
            ) {
                self.object = object
                self.id = id
                self.state = state
                self.buyer = buyer
                self.replaces = replaces
                self.attachments = attachments
            }
        }
    }

    extension ShopContracts.API.Orders.Request {
        @Form(keys: .snake, arrays: .repeated)
        public struct Update: Hashable, Sendable, Form.Coded {
            public var note: Shop.Change<ShopContracts.API.Orders.Request.Update.Note>?
            public var quota: Coder::Coder.Text<UInt64>?
            public var filter: Shop.FilterForm?
            public var created: ShopContracts.API.Orders.Request.Update.Created?

            public init(
                note: Shop.Change<ShopContracts.API.Orders.Request.Update.Note>? = nil,
                quota: Coder::Coder.Text<UInt64>? = nil,
                filter: Shop.FilterForm? = nil,
                created: ShopContracts.API.Orders.Request.Update.Created? = nil
            ) {
                self.note = note
                self.quota = quota
                self.filter = filter
                self.created = created
            }
        }
    }

    extension ShopContracts.API.Orders {
        public enum Reply {}
    }

    extension ShopContracts.API.Orders.Reply {
        public struct CreateHeaders: Hashable, Sendable, HTTP.Header.Record {
            public var xRateLimit: Int64?

            public init(xRateLimit: Int64? = nil) {
                self.xRateLimit = xRateLimit
            }
        }
    }

    extension ShopContracts.API.Orders.Reply {
        public enum CreateReply: Hashable, Sendable {
            case ok(Shop.Order)
            case accepted(Shop.Buyer)
            case noContent
        }
    }

    extension ShopContracts.API.Orders.Request.ListQuery.State {
        public var description: String { rawValue }
    }

    extension ShopContracts.API.Orders.Request.ListQuery {
        public enum State: String, Hashable, Sendable, Form.Coded, CustomStringConvertible {
            case open
            case inTransit = "in_transit"
        }
    }

    extension ShopContracts.API.Orders.Request.CreateHeaders.Values: Swift.CustomReflectable {
        public var customMirror: Swift.Mirror {
            Swift.Mirror(
                self,
                children: [
                    "idempotencyKey": "hidden"
                ],
                displayStyle: .struct
            )
        }
    }

    extension ShopContracts.API.Orders.Request.CreateHeaders {
        public static var names: [String] { ["Idempotency-Key"] }
        public static var lists: [String] { [] }
        public static var prefixes: [String] { ["X-Label-"] }

        public init(values: Values, prefixed: [String: [String: String]]) {
            self.init(idempotencyKey: values.idempotencyKey, xLabel: prefixed["X-Label-"] ?? [:])
        }

        public var values: Values { .init(idempotencyKey: idempotencyKey) }

        public var prefixed: [String: [String: String]] { ["X-Label-": xLabel] }
    }

    extension ShopContracts.API.Orders.Request.CreateHeaders {
        @Form(keys: .snake, arrays: .repeated)
        public struct Values: Hashable, Sendable, Form.Coded {
            @Named("Idempotency-Key")
            public var idempotencyKey: String

            public init(idempotencyKey: String) {
                self.idempotencyKey = idempotencyKey
            }
        }
    }

    extension ShopContracts.API.Orders.Request.CreateHeaders: Swift.CustomReflectable {
        public var customMirror: Swift.Mirror {
            Swift.Mirror(
                self,
                children: [
                    "idempotencyKey": "hidden",
                    "xLabel": xLabel as Any,
                ],
                displayStyle: .struct
            )
        }
    }

    extension ShopContracts.API.Orders.Request.Create.Object {
        public var description: String { rawValue }
    }

    extension ShopContracts.API.Orders.Request.Create.State {
        public init(rawValue: String) {
            self =
                switch rawValue {
                case "open": .open
                case "in_transit": .inTransit
                default: .other(rawValue)
                }
        }

        public var rawValue: String { description }

        public var description: String {
            switch self {
            case .open: "open"
            case .inTransit: "in_transit"
            case .other(let value): value
            }
        }
    }

    extension ShopContracts.API.Orders.Request.Create {
        public enum Object: String, Hashable, Sendable, JSON.Coded, CustomStringConvertible {
            case order
        }
    }

    extension ShopContracts.API.Orders.Request.Create {
        public enum State: Hashable, Sendable, JSON.Coded, RawRepresentable, CustomStringConvertible {
            case open
            case inTransit
            case other(String)
        }
    }

    extension ShopContracts.API.Orders.Reply.CreateHeaders {
        public static var names: [String] { ["X-Rate-Limit"] }
        public static var lists: [String] { [] }
        public static var prefixes: [String] { [] }

        public init(values: Values, prefixed: [String: [String: String]]) {
            self.init(xRateLimit: values.xRateLimit)
        }

        public var values: Values { .init(xRateLimit: xRateLimit) }

        public var prefixed: [String: [String: String]] { [:] }
    }

    extension ShopContracts.API.Orders.Reply.CreateHeaders {
        @Form(keys: .snake, arrays: .repeated)
        public struct Values: Hashable, Sendable, Form.Coded {
            @Named("X-Rate-Limit")
            public var xRateLimit: Int64?

            public init(xRateLimit: Int64? = nil) {
                self.xRateLimit = xRateLimit
            }
        }
    }

    extension ShopContracts.API.Orders.Reply.CreateReply {
        static var coder: HTTP.Reply.Cases<ShopContracts.API.Orders.Reply.CreateReply> {
            .init(
                reading: { (status: HTTP.Status, reply: inout HTTP.Router.Response) throws(HTTP.Router.Error) in
                    switch status.code {
                    case 200: .ok(try HTTP.Reply.JSON(Shop.Order.coder).parse(&reply))
                    case 202: .accepted(try HTTP.Reply.JSON(Shop.Buyer.coder).parse(&reply))
                    case 204: .noContent
                    default: throw .malformed
                    }
                },
                writing: { (value: ShopContracts.API.Orders.Reply.CreateReply, status: HTTP.Status, reply: inout HTTP.Router.Response) throws(HTTP.Router.Error) in
                    switch (value, status.code) {
                    case (.ok(let value), 200): try HTTP.Reply.JSON(Shop.Order.coder).serialize(value, into: &reply)
                    case (.accepted(let value), 202): try HTTP.Reply.JSON(Shop.Buyer.coder).serialize(value, into: &reply)
                    case (.noContent, 204): break
                    default: throw .unprintable
                    }
                }
            )
        }
    }

    extension ShopContracts.API.Orders.Request.Update.Note {
        public var description: String { rawValue }
    }

    extension ShopContracts.API.Orders.Request.Update.Created {
        public static var fields: Shop.Choices<Self> {
            .init(
                read: { (node: Form.Node) throws(Form.Error) in
                    if let value = Shop.read(ShopContracts.API.Orders.Request.Update.Created.Object.fields, node) { return .object(value) }
                    if let value = Shop.read(Int64.fields, node) { return .integer(value) }
                    throw .shape(path: [], expected: "one of 2 forms")
                },
                write: { (value: Self, node: inout Form.Node) throws(Form.Error) in
                    switch value {
                    case .object(let value): try ShopContracts.API.Orders.Request.Update.Created.Object.fields.serialize(value, into: &node)
                    case .integer(let value): try Int64.fields.serialize(value, into: &node)
                    }
                }
            )
        }
    }

    extension ShopContracts.API.Orders.Request.Update.Created {
        @Form(keys: .snake, arrays: .repeated)
        public struct Object: Hashable, Sendable, Form.Coded {
            public var after: Int64?

            public init(after: Int64? = nil) {
                self.after = after
            }
        }
    }

    extension ShopContracts.API.Orders.Request.Update {
        public enum Note: String, Hashable, Sendable, Form.Coded, CustomStringConvertible {
            case gift
            case plain
        }
    }

    extension ShopContracts.API.Orders.Request.Update {
        public indirect enum Created: Hashable, Sendable, Form.Coded {
            case object(ShopContracts.API.Orders.Request.Update.Created.Object)
            case integer(Int64)
        }
    }
#endif
