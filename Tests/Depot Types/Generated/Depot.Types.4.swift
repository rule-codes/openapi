#if Compiled
    public import XML

    extension Depot {
        public struct AddItemResponseType: Hashable, Sendable, XML.Coded {
            public var itemId: String
            public var fee: [Depot.AmountType]?

            public init(itemId: String, fee: [Depot.AmountType]? = nil) {
                self.itemId = itemId
                self.fee = fee
            }
        }
    }

    extension Depot.AddItemResponseType {
        public static var markup: XML.Coder<Self> {
            .init(
                read: { (xml: XML) throws(XML.Error) in
                    Self(
                        itemId: try XML.Member("ItemId", String.markup).required(in: xml),
                        fee: try XML.Member(each: "Fee", Depot.AmountType.markup).optional(in: xml)
                    )
                },
                write: { (value: Self, xml: inout XML) throws(XML.Error) in
                    try XML.Member("ItemId", String.markup).write(value.itemId, into: &xml)
                    try XML.Member(each: "Fee", Depot.AmountType.markup).write(value.fee, into: &xml)
                }
            )
        }
    }
#endif
