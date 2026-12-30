#if Compiled
    public import Form
    public import HTTP
    import HTTP_Router_Form
    public import HTTP_Router_Interface
    public import HTTP_Router_Reply
    public import HTTP_Router_XML
    import IETF_RFC_9110
    public import Interface
    public import Shop_Types
    public import XML

    extension ShopContracts {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct API: API.Interface, Sendable {
            public protocol Interface {
                var counters: ShopContracts.API.Counters { get }
                var orders: ShopContracts.API.Orders { get }
                var status: ShopContracts.API.Status { get }
                var labels: ShopContracts.API.Labels { get }
                var files: ShopContracts.API.Files { get }
                var grants: ShopContracts.API.Grants { get }
                var samples: ShopContracts.API.Samples { get }
                var chat: ShopContracts.API.Chat { get }
                var tail: ShopContracts.API.Tail { get }
                var replay: ShopContracts.API.Replay { get }
                var selection: ShopContracts.API.Selection { get }
                var alerts: ShopContracts.API.Alerts { get }
                var raw: ShopContracts.API.Raw { get }
                var watch: ShopContracts.API.Watch { get }
                var jobs: ShopContracts.API.Jobs { get }
                var gates: ShopContracts.API.Gates { get }
                var imports: ShopContracts.API.Imports { get }
                var receipts: ShopContracts.API.Receipts { get }
                var zips: ShopContracts.API.Zips { get }
                var members: ShopContracts.API.Members { get }
                func assumeRole(_ request: ShopContracts.API.Request.AssumeRole) async throws(Shop.Failure) -> ShopContracts.API.Reply.AssumeRole
            }
        }
    }

    extension ShopContracts.API: HTTP.Interface {}

    extension ShopContracts.API.AssumeRole: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            "v1"
            HTTP.Body.form(ShopContracts.API.Request.AssumeRole.self, in: .dotted, marks: ["Action": "AssumeRole", "Version": "1"])
        }

        public static var reply: HTTP.Reply.Answer<HTTP.Reply.XML<ShopContracts.API.Reply.AssumeRole>, Shop.Failure.Refusal> {
            .init(HTTP.Reply.XML(ShopContracts.API.Reply.AssumeRole.markup, as: "AssumeRoleResult", within: "AssumeRoleResponse"), or: Shop.Failure.refusal)
        }
    }

    extension ShopContracts.API {
        public enum Request {}
    }

    extension ShopContracts.API.Request {
        public struct AssumeRole: Hashable, Sendable, Form.Coded {
            public var role: String
            public var tags: [ShopContracts.API.Request.AssumeRole.Tags]?

            public init(role: String, tags: [ShopContracts.API.Request.AssumeRole.Tags]? = nil) {
                self.role = role
                self.tags = tags
            }
        }
    }

    extension ShopContracts.API {
        public enum Reply {}
    }

    extension ShopContracts.API.Reply {
        public struct AssumeRole: Hashable, Sendable, XML.Coded {
            public var arn: String

            public init(arn: String) {
                self.arn = arn
            }
        }
    }

    extension ShopContracts.API.Structure {
        public typealias Offered = Interface::Interface.Offer<
            Interface::Interface.Empty<ShopContracts.API>,
            Interface::Interface.Cons<
                ShopContracts.API.Structure.counters,
                Interface::Interface.Cons<
                    ShopContracts.API.Structure.orders,
                    Interface::Interface.Cons<
                        ShopContracts.API.Structure.status,
                        Interface::Interface.Cons<
                            ShopContracts.API.Structure.labels,
                            Interface::Interface.Cons<
                                ShopContracts.API.Structure.samples,
                                Interface::Interface.Cons<
                                    ShopContracts.API.Structure.chat,
                                    Interface::Interface.Cons<
                                        ShopContracts.API.Structure.raw,
                                        Interface::Interface.Cons<
                                            ShopContracts.API.Structure.jobs,
                                            Interface::Interface.Cons<
                                                ShopContracts.API.Structure.gates,
                                                Interface::Interface.Cons<
                                                    ShopContracts.API.Structure.imports,
                                                    Interface::Interface.Cons<
                                                        ShopContracts.API.Structure.receipts,
                                                        Interface::Interface.Cons<ShopContracts.API.Structure.members, Interface::Interface.Empty<ShopContracts.API>>
                                                    >
                                                >
                                            >
                                        >
                                    >
                                >
                            >
                        >
                    >
                >
            >
        >
    }

    extension ShopContracts.API.Request.AssumeRole.Tags {
        public static var fields: Shop.Choices<Self> {
            .init(
                read: { (node: Form.Node) throws(Form.Error) in
                    Self(
                        key: try Form.Member("Key", String.fields).read(from: node)
                    )
                },
                write: { (value: Self, node: inout Form.Node) throws(Form.Error) in
                    var members: [Form.Node.Member] = []
                    try Form.Member("Key", String.fields).write(value.key, into: &members)
                    node = Form.Node(record: members)
                }
            )
        }
    }

    extension ShopContracts.API.Request.AssumeRole {
        public static var fields: Shop.Choices<Self> {
            .init(
                read: { (node: Form.Node) throws(Form.Error) in
                    Self(
                        role: try Form.Member("Role", String.fields).read(from: node),
                        tags: try Form.Member("Tags", Form.Optional(Form.Numbered(ShopContracts.API.Request.AssumeRole.Tags.fields, under: "member"))).read(from: node)
                    )
                },
                write: { (value: Self, node: inout Form.Node) throws(Form.Error) in
                    var members: [Form.Node.Member] = []
                    try Form.Member("Role", String.fields).write(value.role, into: &members)
                    try Form.Member("Tags", Form.Optional(Form.Numbered(ShopContracts.API.Request.AssumeRole.Tags.fields, under: "member"))).write(value.tags, into: &members)
                    node = Form.Node(record: members)
                }
            )
        }
    }

    extension ShopContracts.API.Request.AssumeRole {
        public struct Tags: Hashable, Sendable, Form.Coded {
            public var key: String

            public init(key: String) {
                self.key = key
            }
        }
    }

    extension ShopContracts.API.Request.AssumeRole: Swift.CustomReflectable {
        public var customMirror: Swift.Mirror {
            Swift.Mirror(
                self,
                children: [
                    "role": "hidden",
                    "tags": tags as Any,
                ],
                displayStyle: .struct
            )
        }
    }

    extension ShopContracts.API.Reply.AssumeRole {
        public static var markup: XML.Coder<Self> {
            .init(
                read: { (xml: XML) throws(XML.Error) in
                    Self(
                        arn: try XML.Member("Arn", String.markup).required(in: xml)
                    )
                },
                write: { (value: Self, xml: inout XML) throws(XML.Error) in
                    try XML.Member("Arn", String.markup).write(value.arn, into: &xml)
                }
            )
        }
    }
#endif
