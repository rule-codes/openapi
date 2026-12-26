#if Compiled
    public import XML

    extension Shop {
        public enum Selection: Hashable, Sendable, XML.Coded {
            indirect case records(Shop.Records)
            indirect case stats(Shop.Stats)
            indirect case end(XML)
            case other(XML)
        }
    }

    extension Shop.Selection {
        public static var markup: XML.Coder<Self> {
            .init(
                read: { (xml: XML) throws(XML.Error) in
                    if let value = try XML.Member("Records", Shop.Records.markup).optional(in: xml) { return .records(value) }
                    if let value = try XML.Member("Stats", Shop.Stats.markup).optional(in: xml) { return .stats(value) }
                    if let value = try XML.Member("End", XML.markup).optional(in: xml) { return .end(value) }
                    return .other(xml)
                },
                write: { (value: Self, xml: inout XML) throws(XML.Error) in
                    switch value {
                    case .records(let value): try XML.Member("Records", Shop.Records.markup).write(value, into: &xml)
                    case .stats(let value): try XML.Member("Stats", Shop.Stats.markup).write(value, into: &xml)
                    case .end(let value): try XML.Member("End", XML.markup).write(value, into: &xml)
                    case .other(let value): try XML.markup.write(value, &xml)
                    }
                }
            )
        }
    }
#endif
