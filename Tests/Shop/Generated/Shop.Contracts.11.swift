#if Compiled
    public import Coder
    import Coder_Macros
    public import Decimal
    public import Domain
    public import Email
    import Email_Form
    import Email_JSON
    public import Form
    import Form_Decimal
    import Form_Domain
    import Form_IETF_RFC_3339
    import Form_IETF_RFC_3986
    import Form_IETF_RFC_4122
    import Form_IETF_RFC_4291
    import Form_IETF_RFC_4648
    import Form_IETF_RFC_5646
    import Form_IETF_RFC_6570
    import Form_IETF_RFC_791
    import Form_ISO_4217
    public import Form_Macros
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Form
    public import HTTP_Router_Interface
    public import HTTP_Router_JSON
    public import HTTP_Router_Reply
    public import IETF_RFC_3339
    public import IETF_RFC_3986
    public import IETF_RFC_4291
    public import IETF_RFC_4648
    public import IETF_RFC_5646
    public import IETF_RFC_6570
    public import IETF_RFC_791
    public import IETF_RFC_9110
    public import IETF_RFC_9562
    public import ISO_4217
    public import Interface
    public import JSON
    public import JSON_Decimal
    import JSON_Domain
    import JSON_IETF_RFC_3339
    import JSON_IETF_RFC_3986
    import JSON_IETF_RFC_4291
    import JSON_IETF_RFC_4648
    import JSON_IETF_RFC_5646
    import JSON_IETF_RFC_6570
    import JSON_IETF_RFC_791
    import JSON_IETF_RFC_9562
    import JSON_ISO_4217
    public import JSON_Macros
    public import Shop_Types

    extension ShopContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Samples: Samples.Interface, Sendable {
            public protocol Interface {
                var changes: ShopContracts.API.Samples.Changes { get }
                func update(
                    sampleId: Coder::Coder.Text<IETF.RFC.`9562`.UUID>,
                    _ query: ShopContracts.API.Samples.Request.UpdateQuery,
                    _ headers: ShopContracts.API.Samples.Request.UpdateHeaders,
                    _ request: ShopContracts.API.Samples.Request.Update
                ) async throws(Shop.Failure) -> HTTP.Reply.Message<ShopContracts.API.Samples.Reply.UpdateHeaders, Shop.Sample>
            }
        }
    }

    extension ShopContracts.API.Samples: HTTP.Interface {}

    extension ShopContracts.API.Samples.Update: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "v1/samples"
            HTTP.Segment.form(Coder::Coder.Text<IETF.RFC.`9562`.UUID>.self)
            HTTP.Query.form(ShopContracts.API.Samples.Request.UpdateQuery.self)
            HTTP.Header.record(ShopContracts.API.Samples.Request.UpdateHeaders.self)
            HTTP.Body.json(ShopContracts.API.Samples.Request.Update.self)
        }

        public static var reply:
            HTTP.Reply.Answer<HTTP.Reply.Parts<HTTP.Header.Form<HTTP.Router.Response, ShopContracts.API.Samples.Reply.UpdateHeaders>, HTTP.Reply.JSON<Shop.Sample.Codec>>, Shop.Failure.Refusal>
        {
            .init(HTTP.Reply.Parts(HTTP.Header.reply(ShopContracts.API.Samples.Reply.UpdateHeaders.self), HTTP.Reply.JSON(Shop.Sample.coder)), or: Shop.Failure.refusal)
        }
    }

    extension ShopContracts.API.Samples {
        public enum Request {}
    }

    extension ShopContracts.API.Samples.Request {
        @Form(keys: .snake, arrays: .repeated)
        public struct UpdateQuery: Hashable, Sendable, Form.Coded {
            public var since: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>?

            public init(since: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>? = nil) {
                self.since = since
            }
        }
    }

    extension ShopContracts.API.Samples.Request {
        public struct UpdateHeaders: Hashable, Sendable, HTTP.Header.Record {
            public var xTrace: Coder::Coder.Text<IETF.RFC.`9562`.UUID>?

            public init(xTrace: Coder::Coder.Text<IETF.RFC.`9562`.UUID>? = nil) {
                self.xTrace = xTrace
            }
        }
    }

    extension ShopContracts.API.Samples.Request {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Update: Hashable, Sendable, JSON.Coded {
            public var at: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>?
            public var day: Coder::Coder.Text<IETF.RFC.`3339`.FullDate>?
            public var hour: Coder::Coder.Text<IETF.RFC.`3339`.FullTime>?
            public var key: Coder::Coder.Text<IETF.RFC.`9562`.UUID>?
            public var link: Coder::Coder.Text<IETF.RFC.`3986`.URI>?
            public var pattern: Coder::Coder.Text<IETF.RFC.`6570`.Template>?
            public var mail: Coder::Coder.Text<Email::Email.Address>?
            public var host: Coder::Coder.Text<Domain::Domain>?
            public var near: Coder::Coder.Text<IETF.RFC.`791`.IPv4.Address>?
            public var far: Coder::Coder.Text<IETF.RFC.`4291`.IPv6.Address>?
            public var price: Coder::Coder.Text<Decimal::Decimal.Format128>?
            public var cost: JSON.Decimal?
            public var total: Coder::Coder.Text<Int64>?
            public var ceiling: Coder::Coder.Text<UInt64>?
            public var currency: Coder::Coder.Text<ISO.`4217`.Code>?
            public var language: Coder::Coder.Text<IETF.RFC.`5646`.Tag>?
            public var seal: IETF.RFC.`4648`.Base64.Bytes?
            public var token: IETF.RFC.`4648`.Base64.URL.Bytes?
            public var owner: ShopContracts.API.Samples.Request.Update.Owner?
            public var extra: JSON?

            public init(
                at: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>? = nil,
                day: Coder::Coder.Text<IETF.RFC.`3339`.FullDate>? = nil,
                hour: Coder::Coder.Text<IETF.RFC.`3339`.FullTime>? = nil,
                key: Coder::Coder.Text<IETF.RFC.`9562`.UUID>? = nil,
                link: Coder::Coder.Text<IETF.RFC.`3986`.URI>? = nil,
                pattern: Coder::Coder.Text<IETF.RFC.`6570`.Template>? = nil,
                mail: Coder::Coder.Text<Email::Email.Address>? = nil,
                host: Coder::Coder.Text<Domain::Domain>? = nil,
                near: Coder::Coder.Text<IETF.RFC.`791`.IPv4.Address>? = nil,
                far: Coder::Coder.Text<IETF.RFC.`4291`.IPv6.Address>? = nil,
                price: Coder::Coder.Text<Decimal::Decimal.Format128>? = nil,
                cost: JSON.Decimal? = nil,
                total: Coder::Coder.Text<Int64>? = nil,
                ceiling: Coder::Coder.Text<UInt64>? = nil,
                currency: Coder::Coder.Text<ISO.`4217`.Code>? = nil,
                language: Coder::Coder.Text<IETF.RFC.`5646`.Tag>? = nil,
                seal: IETF.RFC.`4648`.Base64.Bytes? = nil,
                token: IETF.RFC.`4648`.Base64.URL.Bytes? = nil,
                owner: ShopContracts.API.Samples.Request.Update.Owner? = nil,
                extra: JSON? = nil
            ) {
                self.at = at
                self.day = day
                self.hour = hour
                self.key = key
                self.link = link
                self.pattern = pattern
                self.mail = mail
                self.host = host
                self.near = near
                self.far = far
                self.price = price
                self.cost = cost
                self.total = total
                self.ceiling = ceiling
                self.currency = currency
                self.language = language
                self.seal = seal
                self.token = token
                self.owner = owner
                self.extra = extra
            }
        }
    }

    extension ShopContracts.API.Samples {
        public enum Reply {}
    }

    extension ShopContracts.API.Samples.Reply {
        public struct UpdateHeaders: Hashable, Sendable, HTTP.Header.Record {
            public var xNext: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>

            public init(xNext: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>) {
                self.xNext = xNext
            }
        }
    }

    extension ShopContracts.API.Samples.Structure {
        public typealias Offered = Interface::Interface.Offer<
            Interface::Interface.Cons<ShopContracts.API.Samples.Update, Interface::Interface.Empty<ShopContracts.API.Samples>>,
            Interface::Interface.Empty<ShopContracts.API.Samples>
        >
    }

    extension ShopContracts.API.Samples.Request.UpdateHeaders {
        public static var names: [String] { ["X-Trace"] }
        public static var lists: [String] { [] }
        public static var prefixes: [String] { [] }

        public init(values: Values, prefixed: [String: [String: String]]) {
            self.init(xTrace: values.xTrace)
        }

        public var values: Values { .init(xTrace: xTrace) }

        public var prefixed: [String: [String: String]] { [:] }
    }

    extension ShopContracts.API.Samples.Request.UpdateHeaders {
        @Form(keys: .snake, arrays: .repeated)
        public struct Values: Hashable, Sendable, Form.Coded {
            @Named("X-Trace")
            public var xTrace: Coder::Coder.Text<IETF.RFC.`9562`.UUID>?

            public init(xTrace: Coder::Coder.Text<IETF.RFC.`9562`.UUID>? = nil) {
                self.xTrace = xTrace
            }
        }
    }

    extension ShopContracts.API.Samples.Request.Update.Owner {
        public static var coder: Shop.Alternatives<Self> {
            .init(
                read: { (json: JSON) throws(JSON.Error) in
                    if json.isString { return .text(try Coder::Coder.Text<IETF.RFC.`9562`.UUID>.coder.parse(json: json)) }
                    if json.isNumber { return .integer(try Int64.coder.parse(json: json)) }
                    return .other(json)
                },
                write: { (value: Self) throws(JSON.Error) in
                    switch value {
                    case .text(let value): try Coder::Coder.Text<IETF.RFC.`9562`.UUID>.coder.json(value)
                    case .integer(let value): try Int64.coder.json(value)
                    case .other(let value): value
                    }
                }
            )
        }
    }

    extension ShopContracts.API.Samples.Request.Update {
        public enum Owner: Hashable, Sendable, JSON.Coded {
            indirect case text(Coder::Coder.Text<IETF.RFC.`9562`.UUID>)
            indirect case integer(Int64)
            case other(JSON)
        }
    }

    extension ShopContracts.API.Samples.Request.Update: Swift.CustomReflectable {
        public var customMirror: Swift.Mirror {
            Swift.Mirror(
                self,
                children: [
                    "at": at as Any,
                    "day": day as Any,
                    "hour": hour as Any,
                    "key": key as Any,
                    "link": link as Any,
                    "pattern": pattern as Any,
                    "mail": mail as Any,
                    "host": host as Any,
                    "near": near as Any,
                    "far": far as Any,
                    "price": price as Any,
                    "cost": cost as Any,
                    "total": total as Any,
                    "ceiling": ceiling as Any,
                    "currency": currency as Any,
                    "language": language as Any,
                    "seal": seal as Any,
                    "token": token.map { _ in "hidden" } as Any,
                    "owner": owner as Any,
                    "extra": extra as Any,
                ],
                displayStyle: .struct
            )
        }
    }

    extension ShopContracts.API.Samples.Reply.UpdateHeaders {
        public static var names: [String] { ["X-Next"] }
        public static var lists: [String] { [] }
        public static var prefixes: [String] { [] }

        public init(values: Values, prefixed: [String: [String: String]]) {
            self.init(xNext: values.xNext)
        }

        public var values: Values { .init(xNext: xNext) }

        public var prefixed: [String: [String: String]] { [:] }
    }

    extension ShopContracts.API.Samples.Reply.UpdateHeaders {
        @Form(keys: .snake, arrays: .repeated)
        public struct Values: Hashable, Sendable, Form.Coded {
            @Named("X-Next")
            public var xNext: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>

            public init(xNext: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>) {
                self.xNext = xNext
            }
        }
    }
#endif
