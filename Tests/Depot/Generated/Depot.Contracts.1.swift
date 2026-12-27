#if Compiled
    public import Coder
    import Coder_Macros
    public import Depot_Types
    public import Form
    public import Form_Macros
    import Form_XML
    public import GS1_General_Specifications_Standard
    import GS1_General_Specifications_Standard_Form
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Form
    public import HTTP_Router_Interface
    public import HTTP_Router_Reply
    public import HTTP_Router_XML
    import IETF_RFC_9110
    public import Interface
    import W3C_SOAP
    public import XML

    extension DepotContracts {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct API: API.Interface, Sendable {
            public protocol Interface {
                func addItem(_ headers: DepotContracts.API.Request.AddItemHeaders, _ request: DepotContracts.API.Request.AddItem) async throws(Depot.Failure) -> Depot.AddItemResponseType
                func findItems(_ headers: DepotContracts.API.Request.FindItemsHeaders, _ request: DepotContracts.API.Request.FindItems) async throws(Depot.Failure) -> Depot.FindItemsResponse
                func ping(_ headers: DepotContracts.API.Request.PingHeaders, _ request: DepotContracts.API.Request.Ping) async throws(Depot.Failure)
                func notify(_ headers: DepotContracts.API.Request.NotifyHeaders, _ request: DepotContracts.API.Request.Notify) async throws(Depot.Failure)
            }
        }
    }

    extension DepotContracts.API: HTTP.Interface {}

    extension DepotContracts.API.AddItem: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "soap"
            HTTP.Header.Exact<HTTP.Router.Request>(.init(unchecked: "SOAPAction"), .init(unchecked: "\"\""))
            HTTP.Query.Pair("call", "AddItem")
            HTTP.Header.record(DepotContracts.API.Request.AddItemHeaders.self)
            HTTP.Body.Coded(HTTP.Body.XML(DepotContracts.API.Request.AddItem.markup, as: W3C.SOAP.Edition.v1_1.envelope, type: "text", subtype: "xml"))
        }

        public static var reply: HTTP.Reply.Answer<HTTP.Reply.XML<Depot.AddItemResponseType>, Depot.Failure.Refusal> {
            .init(
                HTTP.Reply.XML(
                    XML.Coder(XML.Member(XML.Tag("AddItemResponse", namespace: "urn:depot:messages"), Depot.AddItemResponseType.markup, within: W3C.SOAP.Edition.v1_1.body)),
                    as: W3C.SOAP.Edition.v1_1.envelope
                ),
                or: Depot.Failure.refusal
            )
        }
    }

    extension DepotContracts.API.FindItems: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "soap"
            HTTP.Header.Exact<HTTP.Router.Request>(.init(unchecked: "SOAPAction"), .init(unchecked: "\"urn:depot/FindItems\""))
            HTTP.Query.Pair("call", "FindItems")
            HTTP.Header.record(DepotContracts.API.Request.FindItemsHeaders.self)
            HTTP.Body.Coded(
                HTTP.Body.XML(
                    XML.Coder(XML.Member(XML.Tag("FindItems", namespace: "urn:depot:messages"), DepotContracts.API.Request.FindItems.markup, within: W3C.SOAP.Edition.v1_1.body)),
                    as: W3C.SOAP.Edition.v1_1.envelope,
                    type: "text",
                    subtype: "xml"
                )
            )
        }

        public static var reply: HTTP.Reply.Answer<HTTP.Reply.XML<Depot.FindItemsResponse>, Depot.Failure.Refusal> {
            .init(
                HTTP.Reply.XML(
                    XML.Coder(XML.Member(XML.Tag("FindItemsResponse", namespace: "urn:depot:messages"), Depot.FindItemsResponse.markup, within: W3C.SOAP.Edition.v1_1.body)),
                    as: W3C.SOAP.Edition.v1_1.envelope
                ),
                or: Depot.Failure.refusal
            )
        }
    }

    extension DepotContracts.API.Ping: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "soap"
            HTTP.Header.Exact<HTTP.Router.Request>(.init(unchecked: "SOAPAction"), .init(unchecked: "\"urn:depot/Ping\""))
            HTTP.Query.Pair("call", "Ping")
            HTTP.Header.record(DepotContracts.API.Request.PingHeaders.self)
            HTTP.Body.Coded(
                HTTP.Body.XML(
                    XML.Coder(XML.Member(XML.Tag("Ping", namespace: "urn:depot:messages"), DepotContracts.API.Request.Ping.markup, within: W3C.SOAP.Edition.v1_1.body)),
                    as: W3C.SOAP.Edition.v1_1.envelope,
                    type: "text",
                    subtype: "xml"
                )
            )
        }
    }

    extension DepotContracts.API.Notify: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "soap"
            HTTP.Header.Exact<HTTP.Router.Request>(.init(unchecked: "SOAPAction"), .init(unchecked: "\"\""))
            HTTP.Query.Pair("call", "Notify")
            HTTP.Header.record(DepotContracts.API.Request.NotifyHeaders.self)
            HTTP.Body.Coded(
                HTTP.Body.XML(
                    XML.Coder(XML.Member(XML.Tag("Ping", namespace: "urn:depot:messages"), DepotContracts.API.Request.Notify.markup, within: W3C.SOAP.Edition.v1_1.body)),
                    as: W3C.SOAP.Edition.v1_1.envelope,
                    type: "text",
                    subtype: "xml"
                )
            )
        }
    }

    extension DepotContracts.API {
        public enum Request {}
    }

    extension DepotContracts.API.Request {
        public struct AddItemHeaders: Hashable, Sendable, HTTP.Header.Record {
            public var xDepotSite: String

            public init(xDepotSite: String) {
                self.xDepotSite = xDepotSite
            }
        }
    }

    extension DepotContracts.API.Request {
        public struct AddItem: Hashable, Sendable, XML.Coded {
            public var body: Depot.AddItemRequestType
            public var credentials: Depot.Credentials?

            public init(body: Depot.AddItemRequestType, credentials: Depot.Credentials? = nil) {
                self.body = body
                self.credentials = credentials
            }
        }
    }

    extension DepotContracts.API.Request {
        public struct FindItemsHeaders: Hashable, Sendable, HTTP.Header.Record {
            public var xDepotSite: String

            public init(xDepotSite: String) {
                self.xDepotSite = xDepotSite
            }
        }
    }

    extension DepotContracts.API.Request {
        public struct FindItems: Hashable, Sendable, XML.Coded {
            public var barcode: Coder::Coder.Text<GS1.GeneralSpecificationsStandard.GTIN>?
            public var words: String?
            public var page: Int32?
            public var size: Int32?

            public init(barcode: Coder::Coder.Text<GS1.GeneralSpecificationsStandard.GTIN>? = nil, words: String? = nil, page: Int32? = nil, size: Int32? = nil) {
                self.barcode = barcode
                self.words = words
                self.page = page
                self.size = size
            }
        }
    }

    extension DepotContracts.API.Request {
        public struct PingHeaders: Hashable, Sendable, HTTP.Header.Record {
            public var xDepotSite: String

            public init(xDepotSite: String) {
                self.xDepotSite = xDepotSite
            }
        }
    }

    extension DepotContracts.API.Request {
        public struct Ping: Hashable, Sendable, XML.Coded {

            public init() {
            }
        }
    }

    extension DepotContracts.API.Request {
        public struct NotifyHeaders: Hashable, Sendable, HTTP.Header.Record {
            public var xDepotSite: String

            public init(xDepotSite: String) {
                self.xDepotSite = xDepotSite
            }
        }
    }

    extension DepotContracts.API.Request {
        public struct Notify: Hashable, Sendable, XML.Coded {

            public init() {
            }
        }
    }

    extension DepotContracts.API.Request.AddItemHeaders {
        public static var names: [String] { ["X-Depot-Site"] }
        public static var lists: [String] { [] }
        public static var prefixes: [String] { [] }

        public init(values: Values, prefixed: [String: [String: String]]) {
            self.init(xDepotSite: values.xDepotSite)
        }

        public var values: Values { .init(xDepotSite: xDepotSite) }

        public var prefixed: [String: [String: String]] { [:] }
    }

    extension DepotContracts.API.Request.AddItemHeaders {
        @Form(keys: .snake, arrays: .repeated)
        public struct Values: Hashable, Sendable, Form.Coded {
            @Named("X-Depot-Site")
            public var xDepotSite: String

            public init(xDepotSite: String) {
                self.xDepotSite = xDepotSite
            }
        }
    }

    extension DepotContracts.API.Request.AddItem {
        public static var markup: XML.Coder<Self> {
            .init(
                read: { (xml: XML) throws(XML.Error) in
                    Self(
                        body: try XML.Member(XML.Tag("AddItemRequest", namespace: "urn:depot:messages"), Depot.AddItemRequestType.markup, within: W3C.SOAP.Edition.v1_1.body).required(in: xml),
                        credentials: try XML.Member(XML.Tag("Credentials", namespace: "urn:depot:messages"), Depot.Credentials.markup, within: W3C.SOAP.Edition.v1_1.header).optional(in: xml)
                    )
                },
                write: { (value: Self, xml: inout XML) throws(XML.Error) in
                    try XML.Member(XML.Tag("Credentials", namespace: "urn:depot:messages"), Depot.Credentials.markup, within: W3C.SOAP.Edition.v1_1.header).write(value.credentials, into: &xml)
                    try XML.Member(XML.Tag("AddItemRequest", namespace: "urn:depot:messages"), Depot.AddItemRequestType.markup, within: W3C.SOAP.Edition.v1_1.body).write(value.body, into: &xml)
                }
            )
        }
    }

    extension DepotContracts.API.Request.FindItemsHeaders {
        public static var names: [String] { ["X-Depot-Site"] }
        public static var lists: [String] { [] }
        public static var prefixes: [String] { [] }

        public init(values: Values, prefixed: [String: [String: String]]) {
            self.init(xDepotSite: values.xDepotSite)
        }

        public var values: Values { .init(xDepotSite: xDepotSite) }

        public var prefixed: [String: [String: String]] { [:] }
    }

    extension DepotContracts.API.Request.FindItemsHeaders {
        @Form(keys: .snake, arrays: .repeated)
        public struct Values: Hashable, Sendable, Form.Coded {
            @Named("X-Depot-Site")
            public var xDepotSite: String

            public init(xDepotSite: String) {
                self.xDepotSite = xDepotSite
            }
        }
    }

    extension DepotContracts.API.Request.FindItems {
        public static var markup: XML.Coder<Self> {
            .init(
                read: { (xml: XML) throws(XML.Error) in
                    Self(
                        barcode: try XML.Member("Barcode", XML.Coder(form: Coder::Coder.Text<GS1.GeneralSpecificationsStandard.GTIN>.self)).optional(in: xml),
                        words: try XML.Member("Words", String.markup).optional(in: xml),
                        page: try XML.Member("Page", Int32.markup).optional(in: xml),
                        size: try XML.Member("Size", Int32.markup).optional(in: xml)
                    )
                },
                write: { (value: Self, xml: inout XML) throws(XML.Error) in
                    try XML.Member("Barcode", XML.Coder(form: Coder::Coder.Text<GS1.GeneralSpecificationsStandard.GTIN>.self)).write(value.barcode, into: &xml)
                    try XML.Member("Words", String.markup).write(value.words, into: &xml)
                    try XML.Member("Page", Int32.markup).write(value.page, into: &xml)
                    try XML.Member("Size", Int32.markup).write(value.size, into: &xml)
                }
            )
        }
    }

    extension DepotContracts.API.Request.PingHeaders {
        public static var names: [String] { ["X-Depot-Site"] }
        public static var lists: [String] { [] }
        public static var prefixes: [String] { [] }

        public init(values: Values, prefixed: [String: [String: String]]) {
            self.init(xDepotSite: values.xDepotSite)
        }

        public var values: Values { .init(xDepotSite: xDepotSite) }

        public var prefixed: [String: [String: String]] { [:] }
    }

    extension DepotContracts.API.Request.PingHeaders {
        @Form(keys: .snake, arrays: .repeated)
        public struct Values: Hashable, Sendable, Form.Coded {
            @Named("X-Depot-Site")
            public var xDepotSite: String

            public init(xDepotSite: String) {
                self.xDepotSite = xDepotSite
            }
        }
    }

    extension DepotContracts.API.Request.Ping {
        public static var markup: XML.Coder<Self> {
            .init(
                read: { (_: XML) throws(XML.Error) in
                    Self()
                },
                write: { (_: Self, _: inout XML) throws(XML.Error) in
                }
            )
        }
    }

    extension DepotContracts.API.Request.NotifyHeaders {
        public static var names: [String] { ["X-Depot-Site"] }
        public static var lists: [String] { [] }
        public static var prefixes: [String] { [] }

        public init(values: Values, prefixed: [String: [String: String]]) {
            self.init(xDepotSite: values.xDepotSite)
        }

        public var values: Values { .init(xDepotSite: xDepotSite) }

        public var prefixed: [String: [String: String]] { [:] }
    }

    extension DepotContracts.API.Request.NotifyHeaders {
        @Form(keys: .snake, arrays: .repeated)
        public struct Values: Hashable, Sendable, Form.Coded {
            @Named("X-Depot-Site")
            public var xDepotSite: String

            public init(xDepotSite: String) {
                self.xDepotSite = xDepotSite
            }
        }
    }

    extension DepotContracts.API.Request.Notify {
        public static var markup: XML.Coder<Self> {
            .init(
                read: { (_: XML) throws(XML.Error) in
                    Self()
                },
                write: { (_: Self, _: inout XML) throws(XML.Error) in
                }
            )
        }
    }
#endif
