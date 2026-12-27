#if Compiled
    import Form_IETF_RFC_4648
    import Form_XML
    public import IETF_RFC_4648
    public import XML

    extension Shop {
        public struct Grant: Hashable, Sendable, XML.Coded {
            public var kind: Shop.Grant.Kind
            public var tags: [String]?
            public var parts: [Int64]?
            public var seal: IETF.RFC.`4648`.Base64.Bytes?
            public var filter: Shop.Grant.Filter?
            public var parent: Shop.Nested<Shop.Grant>?

            public init(
                kind: Shop.Grant.Kind,
                tags: [String]? = nil,
                parts: [Int64]? = nil,
                seal: IETF.RFC.`4648`.Base64.Bytes? = nil,
                filter: Shop.Grant.Filter? = nil,
                parent: Shop.Nested<Shop.Grant>? = nil
            ) {
                self.kind = kind
                self.tags = tags
                self.parts = parts
                self.seal = seal
                self.filter = filter
                self.parent = parent
            }
        }
    }

    extension Shop.Grant.Kind {
        public init(rawValue: String) {
            self =
                switch rawValue {
                case "user": .user
                case "group": .group
                default: .other(rawValue)
                }
        }

        public var rawValue: String { description }

        public var description: String {
            switch self {
            case .user: "user"
            case .group: "group"
            case .other(let value): value
            }
        }
    }

    extension Shop.Grant.Filter {
        public static var markup: XML.Coder<Self> {
            .init(
                read: { (xml: XML) throws(XML.Error) in
                    if let value = try XML.Member("Prefix", String.markup).optional(in: xml) { return .prefix(value) }
                    if let value = try XML.Member("Size", Int64.markup).optional(in: xml) { return .size(value) }
                    return .other(xml)
                },
                write: { (value: Self, xml: inout XML) throws(XML.Error) in
                    switch value {
                    case .prefix(let value): try XML.Member("Prefix", String.markup).write(value, into: &xml)
                    case .size(let value): try XML.Member("Size", Int64.markup).write(value, into: &xml)
                    case .other(let value): try XML.markup.write(value, &xml)
                    }
                }
            )
        }
    }

    extension Shop.Grant.Filter: Swift.CustomReflectable {
        public var customMirror: Swift.Mirror {
            switch self {
            case .prefix: Swift.Mirror(self, children: ["prefix": "hidden"], displayStyle: .enum)
            case .size(let value): Swift.Mirror(self, children: ["size": value as Any], displayStyle: .enum)
            case .other: Swift.Mirror(self, children: ["other": "hidden"], displayStyle: .enum)
            }
        }
    }

    extension Shop.Grant {
        public static var markup: XML.Coder<Self> {
            .init(
                read: { (xml: XML) throws(XML.Error) in
                    Self(
                        kind: try XML.Member(attribute: XML.Tag("type", prefix: "xsi", namespace: "http://www.w3.org/2001/XMLSchema-instance"), Shop.Grant.Kind.markup).required(in: xml),
                        tags: try XML.Member("TagSet", XML.Coder.list("Tag", String.markup)).optional(in: xml),
                        parts: try XML.Member(each: "Part", Int64.markup).optional(in: xml),
                        seal: try XML.Member("Seal", XML.Coder(form: IETF.RFC.`4648`.Base64.Bytes.self)).optional(in: xml),
                        filter: try XML.Member("Filter", Shop.Grant.Filter.markup).optional(in: xml),
                        parent: try XML.Member("Parent", Shop.Nested<Shop.Grant>.markup).optional(in: xml)
                    )
                },
                write: { (value: Self, xml: inout XML) throws(XML.Error) in
                    try XML.Member(attribute: XML.Tag("type", prefix: "xsi", namespace: "http://www.w3.org/2001/XMLSchema-instance"), Shop.Grant.Kind.markup).write(value.kind, into: &xml)
                    try XML.Member("TagSet", XML.Coder.list("Tag", String.markup)).write(value.tags, into: &xml)
                    try XML.Member(each: "Part", Int64.markup).write(value.parts, into: &xml)
                    try XML.Member("Seal", XML.Coder(form: IETF.RFC.`4648`.Base64.Bytes.self)).write(value.seal, into: &xml)
                    try XML.Member("Filter", Shop.Grant.Filter.markup).write(value.filter, into: &xml)
                    try XML.Member("Parent", Shop.Nested<Shop.Grant>.markup).write(value.parent, into: &xml)
                }
            )
        }
    }

    extension Shop.Grant {
        public enum Kind: Hashable, Sendable, XML.Coded, RawRepresentable, CustomStringConvertible {
            case user
            case group
            case other(String)
        }
    }

    extension Shop.Grant {
        public enum Filter: Hashable, Sendable, XML.Coded {
            indirect case prefix(String)
            indirect case size(Int64)
            case other(XML)
        }
    }
#endif
