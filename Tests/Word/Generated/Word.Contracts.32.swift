#if Compiled
    public import HTTP
    import HTTP_Router
    public import HTTP_Router_Interface
    public import HTTP_Router_Reply
    public import HTTP_Router_XML
    import IETF_RFC_9110
    public import Interface
    public import Word_Types
    public import XML

    extension WordContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Elements: Elements.Interface, Swift.Sendable {
            public protocol Interface {
                func create(_ request: WordContracts.API.Elements.Request.Create) async throws(Word.Failure) -> Word.Element
            }
        }
    }

    extension WordContracts.API.Elements: HTTP::HTTP.Interface {}

    extension WordContracts.API.Elements.Create: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "elements"
            HTTP::HTTP.Body.Coded(HTTP::HTTP.Body.XML(WordContracts.API.Elements.Request.Create.markup, as: "element"))
        }

        public static var reply: HTTP::HTTP.Reply.Answer<HTTP::HTTP.Reply.XML<Word.Element>, Word.Failure.Refusal> {
            .init(HTTP::HTTP.Reply.XML(Word.Element.markup, as: "element"), or: Word.Failure.refusal)
        }
    }

    extension WordContracts.API.Elements {
        public enum Request {}
    }

    extension WordContracts.API.Elements.Request {
        public struct Create: Swift.Hashable, Swift.Sendable, XML::XML.Coded {
            public var `self`: Swift.String?
            public var `init`: Swift.Int64?
            public var string: WordContracts.API.Elements.Request.Create.String?
            public var child: Word.Element?
            public var any: WordContracts.API.Elements.Request.Create.`Any`?

            public init(
                self _self: Swift.String? = nil,
                init: Swift.Int64? = nil,
                string: WordContracts.API.Elements.Request.Create.String? = nil,
                child: Word.Element? = nil,
                any: WordContracts.API.Elements.Request.Create.`Any`? = nil
            ) {
                self.`self` = _self
                self.`init` = `init`
                self.string = string
                self.child = child
                self.any = any
            }
        }
    }

    extension WordContracts.API.Elements.Request.Create.String {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "markup": .markupValue
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .markupValue: "markup"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.Elements.Request.Create.`Any` {
        public static var markup: XML::XML.Coder<Self> {
            .init(
                read: { (xml: XML::XML) throws(XML::XML.Error) in
                    Self(
                        error: try XML::XML.Member("error", Swift.String.markup).optional(in: xml)
                    )
                },
                write: { (value: Self, xml: inout XML::XML) throws(XML::XML.Error) in
                    try XML::XML.Member("error", Swift.String.markup).write(value.error, into: &xml)
                }
            )
        }
    }

    extension WordContracts.API.Elements.Request.Create {
        public static var markup: XML::XML.Coder<Self> {
            .init(
                read: { (xml: XML::XML) throws(XML::XML.Error) in
                    Self(
                        self: try XML::XML.Member("self", Swift.String.markup).optional(in: xml),
                        init: try XML::XML.Member("init", Swift.Int64.markup).optional(in: xml),
                        string: try XML::XML.Member("string", WordContracts.API.Elements.Request.Create.String.markup).optional(in: xml),
                        child: try XML::XML.Member("element", Word.Element.markup).optional(in: xml),
                        any: try XML::XML.Member("any", WordContracts.API.Elements.Request.Create.`Any`.markup).optional(in: xml)
                    )
                },
                write: { (value: Self, xml: inout XML::XML) throws(XML::XML.Error) in
                    try XML::XML.Member("self", Swift.String.markup).write(value.`self`, into: &xml)
                    try XML::XML.Member("init", Swift.Int64.markup).write(value.`init`, into: &xml)
                    try XML::XML.Member("string", WordContracts.API.Elements.Request.Create.String.markup).write(value.string, into: &xml)
                    try XML::XML.Member("element", Word.Element.markup).write(value.child, into: &xml)
                    try XML::XML.Member("any", WordContracts.API.Elements.Request.Create.`Any`.markup).write(value.any, into: &xml)
                }
            )
        }
    }

    extension WordContracts.API.Elements.Request.Create {
        public enum String: Swift.Hashable, Swift.Sendable, XML::XML.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case markupValue
            case other(Swift.String)
        }
    }

    extension WordContracts.API.Elements.Request.Create {
        public struct `Any`: Swift.Hashable, Swift.Sendable, XML::XML.Coded {
            public var error: Swift.String?

            public init(error: Swift.String? = nil) {
                self.error = error
            }
        }
    }
#endif
