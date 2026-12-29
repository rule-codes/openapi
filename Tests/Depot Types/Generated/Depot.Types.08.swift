#if Compiled
    public import Coder
    public import Decimal
    import Form_Decimal
    import Form_XML
    public import XML

    extension Depot {
        public struct AmountType: Hashable, Sendable, XML.Coded {
            public var value: Coder::Coder.Text<Decimal::Decimal.Format128>
            public var currency: String

            public init(value: Coder::Coder.Text<Decimal::Decimal.Format128>, currency: String) {
                self.value = value
                self.currency = currency
            }
        }
    }

    extension Depot.AmountType {
        public static var markup: XML.Coder<Self> {
            .init(
                read: { (xml: XML) throws(XML.Error) in
                    Self(
                        value: try XML.Member(text: XML.Coder(form: Coder::Coder.Text<Decimal::Decimal.Format128>.self)).required(in: xml),
                        currency: try XML.Member(attribute: "currency", String.markup).required(in: xml)
                    )
                },
                write: { (value: Self, xml: inout XML) throws(XML.Error) in
                    try XML.Member(text: XML.Coder(form: Coder::Coder.Text<Decimal::Decimal.Format128>.self)).write(value.value, into: &xml)
                    try XML.Member(attribute: "currency", String.markup).write(value.currency, into: &xml)
                }
            )
        }
    }
#endif
