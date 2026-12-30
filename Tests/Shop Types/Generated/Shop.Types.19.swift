#if Compiled
    public import XML

    extension Shop {
        public struct Scan: Hashable, Sendable, XML.Coded {
            public var read: Int64?

            public init(read: Int64? = nil) {
                self.read = read
            }
        }
    }

    extension Shop.Scan {
        public static var markup: XML.Coder<Self> {
            .init(
                read: { (xml: XML) throws(XML.Error) in
                    Self(
                        read: try XML.Member("Read", Int64.markup).optional(in: xml)
                    )
                },
                write: { (value: Self, xml: inout XML) throws(XML.Error) in
                    try XML.Member("Read", Int64.markup).write(value.read, into: &xml)
                }
            )
        }
    }
#endif
