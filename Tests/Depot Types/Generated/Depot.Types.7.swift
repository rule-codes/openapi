#if Compiled
    public import Coder
    import Form_IETF_RFC_3339
    import Form_IETF_RFC_3986
    import Form_XML
    public import GS1_General_Specifications_Standard
    import GS1_General_Specifications_Standard_Form
    public import IETF_RFC_3339
    public import IETF_RFC_3986
    public import XML

    extension Depot {
        public struct ItemType: Hashable, Sendable, XML.Coded {
            public var title: String
            public var price: Depot.AmountType
            public var barcode: Coder::Coder.Text<GS1.GeneralSpecificationsStandard.GTIN>?
            public var condition: Depot.ItemType.Condition?
            public var listed: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>?
            public var picture: [Coder::Coder.Text<IETF.RFC.`3986`.URI>]?
            public var part: [Depot.ItemType]?
            public var kept: Depot.Nested<Depot.ItemType>?
            public var extra: XML?
            public var id: String?

            public init(
                title: String,
                price: Depot.AmountType,
                barcode: Coder::Coder.Text<GS1.GeneralSpecificationsStandard.GTIN>? = nil,
                condition: Depot.ItemType.Condition? = nil,
                listed: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>? = nil,
                picture: [Coder::Coder.Text<IETF.RFC.`3986`.URI>]? = nil,
                part: [Depot.ItemType]? = nil,
                kept: Depot.Nested<Depot.ItemType>? = nil,
                extra: XML? = nil,
                id: String? = nil
            ) {
                self.title = title
                self.price = price
                self.barcode = barcode
                self.condition = condition
                self.listed = listed
                self.picture = picture
                self.part = part
                self.kept = kept
                self.extra = extra
                self.id = id
            }
        }
    }

    extension Depot.ItemType.Condition {
        public init(rawValue: String) {
            self =
                switch rawValue {
                case "New": .new
                case "Used": .used
                default: .other(rawValue)
                }
        }

        public var rawValue: String { description }

        public var description: String {
            switch self {
            case .new: "New"
            case .used: "Used"
            case .other(let value): value
            }
        }
    }

    extension Depot.ItemType {
        public static var markup: XML.Coder<Self> {
            .init(
                read: { (xml: XML) throws(XML.Error) in
                    Self(
                        title: try XML.Member("Title", String.markup).required(in: xml),
                        price: try XML.Member("Price", Depot.AmountType.markup).required(in: xml),
                        barcode: try XML.Member("Barcode", XML.Coder(form: Coder::Coder.Text<GS1.GeneralSpecificationsStandard.GTIN>.self)).optional(in: xml),
                        condition: try XML.Member("Condition", Depot.ItemType.Condition.markup).optional(in: xml),
                        listed: try XML.Member("Listed", XML.Coder(form: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>.self)).optional(in: xml),
                        picture: try XML.Member(each: "Picture", XML.Coder(form: Coder::Coder.Text<IETF.RFC.`3986`.URI>.self)).optional(in: xml),
                        part: try XML.Member(each: "Part", Depot.ItemType.markup).optional(in: xml),
                        kept: try XML.Member("Kept", Depot.Nested<Depot.ItemType>.markup).optional(in: xml),
                        extra: try XML.Member("Extra", XML.markup).optional(in: xml),
                        id: try XML.Member(attribute: "id", String.markup).optional(in: xml)
                    )
                },
                write: { (value: Self, xml: inout XML) throws(XML.Error) in
                    try XML.Member("Title", String.markup).write(value.title, into: &xml)
                    try XML.Member("Barcode", XML.Coder(form: Coder::Coder.Text<GS1.GeneralSpecificationsStandard.GTIN>.self)).write(value.barcode, into: &xml)
                    try XML.Member("Price", Depot.AmountType.markup).write(value.price, into: &xml)
                    try XML.Member("Condition", Depot.ItemType.Condition.markup).write(value.condition, into: &xml)
                    try XML.Member("Listed", XML.Coder(form: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>.self)).write(value.listed, into: &xml)
                    try XML.Member(each: "Picture", XML.Coder(form: Coder::Coder.Text<IETF.RFC.`3986`.URI>.self)).write(value.picture, into: &xml)
                    try XML.Member(each: "Part", Depot.ItemType.markup).write(value.part, into: &xml)
                    try XML.Member("Kept", Depot.Nested<Depot.ItemType>.markup).write(value.kept, into: &xml)
                    try XML.Member("Extra", XML.markup).write(value.extra, into: &xml)
                    try XML.Member(attribute: "id", String.markup).write(value.id, into: &xml)
                }
            )
        }
    }

    extension Depot.ItemType {
        public enum Condition: Hashable, Sendable, XML.Coded, RawRepresentable, CustomStringConvertible {
            case new
            case used
            case other(String)
        }
    }
#endif
