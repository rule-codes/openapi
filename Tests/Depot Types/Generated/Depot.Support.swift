#if Compiled
    public import Form
    public import XML

    extension Depot {
        public static func origin() -> String {
            "https://api.depot.example/soap"
        }
    }

    extension Depot {
        public static func markup<Value: Form.Coded & Sendable>(of _: Value.Type) -> XML.Coder<Value> {
            .init(
                text: { (text: String) throws(XML.Error) in
                    var node = Form.Node.value(text)
                    do throws(Form.Error) {
                        return try Value.fields.parse(&node)
                    } catch {
                        throw .typeMismatch(expected: "\(Value.self)", got: text)
                    }
                },
                write: { (value: Value) throws(XML.Error) in
                    var node = Form.Node.empty
                    do throws(Form.Error) {
                        try Value.fields.serialize(value, into: &node)
                    } catch {
                        throw .typeMismatch(expected: "\(Value.self)", got: "a value that has no text")
                    }
                    guard case .value(let text) = node else { return "" }
                    return text
                }
            )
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
