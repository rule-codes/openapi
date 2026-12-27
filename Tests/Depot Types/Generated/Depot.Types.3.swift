#if Compiled
    public import XML

    extension Depot {
        public struct AddItemRequestType: Hashable, Sendable, XML.Coded {
            public var item: Depot.ItemType
            public var version: String?

            public init(item: Depot.ItemType, version: String? = nil) {
                self.item = item
                self.version = version
            }
        }
    }

    extension Depot.AddItemRequestType {
        public static var markup: XML.Coder<Self> {
            .init(
                read: { (xml: XML) throws(XML.Error) in
                    Self(
                        item: try XML.Member("Item", Depot.ItemType.markup).required(in: xml),
                        version: try XML.Member("Version", String.markup).optional(in: xml)
                    )
                },
                write: { (value: Self, xml: inout XML) throws(XML.Error) in
                    try XML.Member("Version", String.markup).write(value.version, into: &xml)
                    try XML.Member("Item", Depot.ItemType.markup).write(value.item, into: &xml)
                }
            )
        }
    }
#endif
