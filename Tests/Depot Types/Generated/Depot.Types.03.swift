#if Compiled
    public import XML

    extension Depot {
        public struct AddItemRequestType: Hashable, Sendable, XML.Coded {
            @available(*, deprecated, message: "Use the batch call.")
            public var item: Depot.ItemType
            public var version: String?

            @diagnose(DeprecatedDeclaration, as: ignored)
            public init(item: Depot.ItemType, version: String? = nil) {
                self.item = item
                self.version = version
            }
        }
    }

    extension Depot.AddItemRequestType {
        @diagnose(DeprecatedDeclaration, as: ignored)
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
