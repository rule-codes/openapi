#if Compiled
    public import XML

    extension Depot {
        public static func origin() -> String {
            "https://api.depot.example/soap"
        }
    }

    extension Depot {
        public struct Nested<Value: Hashable & Sendable & XML.Coded>: Hashable, Sendable, XML.Coded {
            private var storage: [Value]

            public init(_ value: Value) { storage = [value] }
        }
    }

    extension Depot.Nested {
        public var value: Value {
            get { storage[0] }
            set { storage[0] = newValue }
        }

        public static var markup: XML.Coder<Self> {
            .init(
                read: { (xml: XML) throws(XML.Error) in Self(try Value.markup.read(xml)) },
                write: { (value: Self, xml: inout XML) throws(XML.Error) in try Value.markup.write(value.value, &xml) }
            )
        }
    }
#endif
