#if Compiled
    public import XML

    extension Word {
        public struct Element: Swift.Hashable, Swift.Sendable, XML::XML.Coded {
            public var `self`: Swift.String?
            public var `init`: Swift.Int64?
            public var string: Word.Element.String?
            public var child: Word.NestedValue<Word.Element>?
            public var any: Word.Element.`Any`?

            public init(self _self: Swift.String? = nil, init: Swift.Int64? = nil, string: Word.Element.String? = nil, child: Word.NestedValue<Word.Element>? = nil, any: Word.Element.`Any`? = nil) {
                self.`self` = _self
                self.`init` = `init`
                self.string = string
                self.child = child
                self.any = any
            }
        }
    }

    extension Word.Element.String {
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

    extension Word.Element.`Any` {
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

    extension Word.Element {
        public static var markup: XML::XML.Coder<Self> {
            .init(
                read: { (xml: XML::XML) throws(XML::XML.Error) in
                    Self(
                        self: try XML::XML.Member("self", Swift.String.markup).optional(in: xml),
                        init: try XML::XML.Member("init", Swift.Int64.markup).optional(in: xml),
                        string: try XML::XML.Member("string", Word.Element.String.markup).optional(in: xml),
                        child: try XML::XML.Member("element", Word.NestedValue<Word.Element>.markup).optional(in: xml),
                        any: try XML::XML.Member("any", Word.Element.`Any`.markup).optional(in: xml)
                    )
                },
                write: { (value: Self, xml: inout XML::XML) throws(XML::XML.Error) in
                    try XML::XML.Member("self", Swift.String.markup).write(value.`self`, into: &xml)
                    try XML::XML.Member("init", Swift.Int64.markup).write(value.`init`, into: &xml)
                    try XML::XML.Member("string", Word.Element.String.markup).write(value.string, into: &xml)
                    try XML::XML.Member("element", Word.NestedValue<Word.Element>.markup).write(value.child, into: &xml)
                    try XML::XML.Member("any", Word.Element.`Any`.markup).write(value.any, into: &xml)
                }
            )
        }
    }

    extension Word.Element {
        public enum String: Swift.Hashable, Swift.Sendable, XML::XML.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case markupValue
            case other(Swift.String)
        }
    }

    extension Word.Element {
        public struct `Any`: Swift.Hashable, Swift.Sendable, XML::XML.Coded {
            public var error: Swift.String?

            public init(error: Swift.String? = nil) {
                self.error = error
            }
        }
    }
#endif
