#if Compiled
    public import XML

    extension Depot {
        public struct Credentials: Hashable, Sendable, XML.Coded {
            public var token: String

            public init(token: String) {
                self.token = token
            }
        }
    }

    extension Depot.Credentials {
        public static var markup: XML.Coder<Self> {
            .init(
                read: { (xml: XML) throws(XML.Error) in
                    Self(
                        token: try XML.Member("Token", String.markup).required(in: xml)
                    )
                },
                write: { (value: Self, xml: inout XML) throws(XML.Error) in
                    try XML.Member("Token", String.markup).write(value.token, into: &xml)
                }
            )
        }
    }
#endif
