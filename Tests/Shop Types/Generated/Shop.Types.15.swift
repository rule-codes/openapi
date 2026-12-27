#if Compiled
    public import XML

    extension Shop {
        public struct Stats: Hashable, Sendable, XML.Coded {
            public var details: Shop.Scan?

            public init(details: Shop.Scan? = nil) {
                self.details = details
            }
        }
    }

    extension Shop.Stats {
        public static var markup: XML.Coder<Self> {
            .init(
                read: { (xml: XML) throws(XML.Error) in
                    Self(
                        details: try XML.Member("Scan", Shop.Scan.markup).optional(in: xml)
                    )
                },
                write: { (value: Self, xml: inout XML) throws(XML.Error) in
                    try XML.Member("Scan", Shop.Scan.markup).write(value.details, into: &xml)
                }
            )
        }
    }
#endif
