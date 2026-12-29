#if Compiled
    public import XML

    extension Depot {
        public struct FaultDetail: Hashable, Sendable, XML.Coded {
            public var refused: Depot.RefusedType?

            public init(refused: Depot.RefusedType? = nil) {
                self.refused = refused
            }
        }
    }

    extension Depot.FaultDetail {
        public static var markup: XML.Coder<Self> {
            .init(
                read: { (xml: XML) throws(XML.Error) in
                    Self(
                        refused: try XML.Member(XML.Tag("Refused", namespace: "urn:depot:messages"), Depot.RefusedType.markup).optional(in: xml)
                    )
                },
                write: { (value: Self, xml: inout XML) throws(XML.Error) in
                    try XML.Member(XML.Tag("Refused", namespace: "urn:depot:messages"), Depot.RefusedType.markup).write(value.refused, into: &xml)
                }
            )
        }
    }
#endif
