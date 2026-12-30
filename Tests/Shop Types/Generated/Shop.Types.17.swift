#if Compiled
    import Form_IETF_RFC_4648
    import Form_XML
    public import IETF_RFC_4648
    public import XML

    extension Shop {
        public struct Records: Hashable, Sendable, XML.Coded {
            public var payload: IETF.RFC.`4648`.Base64.Bytes?
            public var part: Int64?

            public init(payload: IETF.RFC.`4648`.Base64.Bytes? = nil, part: Int64? = nil) {
                self.payload = payload
                self.part = part
            }
        }
    }

    extension Shop.Records {
        public static var markup: XML.Coder<Self> {
            .init(
                read: { (xml: XML) throws(XML.Error) in
                    Self(
                        payload: try XML.Member("Payload", XML.Coder(form: IETF.RFC.`4648`.Base64.Bytes.self)).optional(in: xml),
                        part: try XML.Member("Part", Int64.markup).optional(in: xml)
                    )
                },
                write: { (value: Self, xml: inout XML) throws(XML.Error) in
                    try XML.Member("Payload", XML.Coder(form: IETF.RFC.`4648`.Base64.Bytes.self)).write(value.payload, into: &xml)
                    try XML.Member("Part", Int64.markup).write(value.part, into: &xml)
                }
            )
        }
    }
#endif
