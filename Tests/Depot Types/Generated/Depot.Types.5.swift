#if Compiled
    public import XML

    extension Depot {
        public struct FindItemsResponse: Hashable, Sendable, XML.Coded {
            public var total: Int32
            public var item: [Depot.ItemType]?

            public init(total: Int32, item: [Depot.ItemType]? = nil) {
                self.total = total
                self.item = item
            }
        }
    }

    extension Depot.FindItemsResponse {
        public static var markup: XML.Coder<Self> {
            .init(
                read: { (xml: XML) throws(XML.Error) in
                    Self(
                        total: try XML.Member("Total", Int32.markup).required(in: xml),
                        item: try XML.Member(each: "Item", Depot.ItemType.markup).optional(in: xml)
                    )
                },
                write: { (value: Self, xml: inout XML) throws(XML.Error) in
                    try XML.Member(each: "Item", Depot.ItemType.markup).write(value.item, into: &xml)
                    try XML.Member("Total", Int32.markup).write(value.total, into: &xml)
                }
            )
        }
    }
#endif
