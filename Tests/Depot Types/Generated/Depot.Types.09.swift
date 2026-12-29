#if Compiled
    public import XML

    extension Depot {
        public struct RefusedType: Hashable, Sendable, XML.Coded {
            public var reason: String

            public init(reason: String) {
                self.reason = reason
            }
        }
    }

    extension Depot.RefusedType {
        public static var markup: XML.Coder<Self> {
            .init(
                read: { (xml: XML) throws(XML.Error) in
                    Self(
                        reason: try XML.Member("Reason", String.markup).required(in: xml)
                    )
                },
                write: { (value: Self, xml: inout XML) throws(XML.Error) in
                    try XML.Member("Reason", String.markup).write(value.reason, into: &xml)
                }
            )
        }
    }
#endif
