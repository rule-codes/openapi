#if Compiled
    public import Form
    public import JSON
    public import XML

    extension Shop {
        public static func ownOrigin(shopId: String, region: String = "eu") -> String {
            "https://\(shopId).\(region).shop.example/v1"
        }
    }

    extension Shop {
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

    extension Shop {
        public static func read<C: Form.Coding>(_ coder: C, _ node: Form.Node) -> C.Output? {
            var node = node
            do throws(C.Failure) {
                return try coder.parse(&node)
            } catch {
                return nil
            }
        }
    }

    extension Shop {
        public static func has(_ json: JSON, _ keys: [String]) -> Bool {
            let present = Set((json.object ?? []).map(\.key))
            return keys.allSatisfy(present.contains)
        }
    }

    extension Shop {
        public struct Choices<Output>: Sendable {
            let read: @Sendable (Form.Node) throws(Form.Error) -> Output
            let write: @Sendable (Output, inout Form.Node) throws(Form.Error) -> Void

            public init(
                read: @escaping @Sendable (Form.Node) throws(Form.Error) -> Output,
                write: @escaping @Sendable (Output, inout Form.Node) throws(Form.Error) -> Void
            ) {
                self.read = read
                self.write = write
            }
        }
    }

    extension Shop.Choices: Form.Coding {
        public typealias Input = Form.Node
        public typealias Buffer = Form.Node
        public typealias Failure = Form.Error

        public func parse(_ input: inout Form.Node) throws(Form.Error) -> Output { try read(input) }

        public func serialize(_ output: borrowing Output, into buffer: inout Form.Node) throws(Form.Error) { try write(copy output, &buffer) }
    }

    extension Shop {
        public struct Alternatives<Output>: Sendable {
            let read: @Sendable (JSON) throws(JSON.Error) -> Output
            let write: @Sendable (Output) throws(JSON.Error) -> JSON

            public init(
                read: @escaping @Sendable (JSON) throws(JSON.Error) -> Output,
                write: @escaping @Sendable (Output) throws(JSON.Error) -> JSON
            ) {
                self.read = read
                self.write = write
            }
        }
    }

    extension Shop.Alternatives: JSON.Coding {
        public typealias Input = JSON.Span.Stream
        public typealias Buffer = [UInt8]
        public typealias Failure = JSON.Error

        public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Output { try read(try JSON.coder.parse(&input)) }

        public func serialize(_ output: borrowing Output, into buffer: inout [UInt8]) throws(JSON.Error) {
            JSON.Encode.encode(try write(copy output).value, into: &buffer)
        }
    }

    extension Shop {
        public struct Encoded<Value: JSON.Coded & Hashable & Sendable>: Hashable, Sendable {
            public var value: Value

            public init(_ value: Value) { self.value = value }
        }
    }

    extension Shop.Encoded: Form.Coded {
        public struct Fields: Form.Coding, Hashable, Sendable {
            public init() {}
        }

        public static var fields: Fields { Fields() }
    }

    extension Shop.Encoded.Fields {
        public typealias Input = Form.Node
        public typealias Output = Shop.Encoded<Value>
        public typealias Buffer = Form.Node
        public typealias Failure = Form.Error

        public var shape: Form.Shape { String.fields.shape }

        public func parse(_ input: inout Form.Node) throws(Form.Error) -> Shop.Encoded<Value> {
            guard case .value(let text) = input else { throw .shape(path: [], expected: "a text of JSON") }
            do throws(JSON.Error) {
                return .init(try Value(jsonString: text))
            } catch {
                throw .invalid(path: [], value: text, expected: "\(Value.self)")
            }
        }

        public func serialize(_ output: borrowing Shop.Encoded<Value>, into buffer: inout Form.Node) throws(Form.Error) {
            var bytes: [UInt8] = []
            JSON.Encode.encode(output.value.json.value, into: &bytes)
            buffer = .value(String(decoding: bytes, as: UTF8.self))
        }
    }

    extension Shop {
        public struct Joined<Element: Hashable & Sendable & Form.Coded>: Hashable, Sendable, ExpressibleByArrayLiteral {
            public var elements: [Element]

            public init(_ elements: [Element]) { self.elements = elements }

            public init(arrayLiteral elements: Element...) { self.elements = elements }
        }
    }

    extension Shop.Joined: Form.Coded {
        public struct Fields: Form.Coding, Hashable, Sendable {
            public init() {}
        }

        public static var fields: Fields { Fields() }
    }

    extension Shop.Joined.Fields {
        public typealias Input = Form.Node
        public typealias Output = Shop.Joined<Element>
        public typealias Buffer = Form.Node
        public typealias Failure = Form.Error

        public var shape: Form.Shape { .array(Element.fields.shape, .joined(by: ",")) }

        public func parse(_ input: inout Form.Node) throws(Form.Error) -> Shop.Joined<Element> {
            guard case .value(let text) = input else { throw .shape(path: [], expected: "a list joined by commas") }
            var elements: [Element] = []
            for part in text.split(separator: ",") {
                var node = Form.Node.value(String(part))
                elements.append(try Element.fields.parse(&node))
            }
            return .init(elements)
        }

        public func serialize(_ output: borrowing Shop.Joined<Element>, into buffer: inout Form.Node) throws(Form.Error) {
            var texts: [String] = []
            for element in output.elements {
                var written = Form.Node.empty
                try Element.fields.serialize(element, into: &written)
                guard case .value(let text) = written else { throw .shape(path: [], expected: "a single value") }
                texts.append(text)
            }
            buffer = texts.isEmpty ? .empty : .value(texts.joined(separator: ","))
        }
    }

    extension Shop {
        public enum Change<Value: Hashable & Sendable>: Hashable, Sendable {
            case removed
            case set(Value)
        }
    }

    extension Shop.Change: Form.Coded where Value: Form.Coded {
        public struct Fields: Form.Coding, Hashable, Sendable {
            public init() {}
        }

        public static var fields: Fields { Fields() }
    }

    extension Shop.Change.Fields {
        public typealias Input = Form.Node
        public typealias Output = Shop.Change<Value>
        public typealias Buffer = Form.Node
        public typealias Failure = Form.Error

        public var shape: Form.Shape {
            var trail = Form.Shape.Trail()
            return shape(in: &trail)
        }

        public func shape(in trail: inout Form.Shape.Trail) -> Form.Shape { .removable(Value.fields.shape(in: &trail)) }

        public func parse(_ input: inout Form.Node) throws(Form.Error) -> Shop.Change<Value> {
            input == .value("") ? .removed : .set(try Value.fields.parse(&input))
        }

        public func serialize(_ output: borrowing Shop.Change<Value>, into buffer: inout Form.Node) throws(Form.Error) {
            switch copy output {
            case .removed: buffer = .value("")
            case .set(let value): try Value.fields.serialize(value, into: &buffer)
            }
        }
    }

    extension Shop {
        public struct Looped<Value: Hashable & Sendable & Form.Coded>: Hashable, Sendable, Form.Coded {
            private var storage: [Value]

            public init(_ value: Value) { storage = [value] }
        }
    }

    extension Shop.Looped {
        public var value: Value {
            get { storage[0] }
            set { storage[0] = newValue }
        }
    }

    extension Shop.Looped {
        public struct Fields: Form.Coding, Hashable, Sendable {
            public init() {}
        }

        public static var fields: Fields { Fields() }
    }

    extension Shop.Looped.Fields {
        public typealias Input = Form.Node
        public typealias Output = Shop.Looped<Value>
        public typealias Buffer = Form.Node
        public typealias Failure = Form.Error

        public func parse(_ input: inout Form.Node) throws(Form.Error) -> Shop.Looped<Value> { .init(try Value.fields.parse(&input)) }

        public func serialize(_ output: borrowing Shop.Looped<Value>, into buffer: inout Form.Node) throws(Form.Error) {
            try Value.fields.serialize(output.value, into: &buffer)
        }
    }

    extension Shop {
        public struct Nested<Value: Hashable & Sendable & XML.Coded>: Hashable, Sendable, XML.Coded {
            private var storage: [Value]

            public init(_ value: Value) { storage = [value] }
        }
    }

    extension Shop.Nested {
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

    extension Shop {
        // TRACKING: rule-codes/toolchain-issues#148. Swift 6.4.x crashes on a generic enum with an indirect case in a consumed input.
        public struct Indirect<Value: Hashable & Sendable & JSON.Coded>: Hashable, Sendable, JSON.Coded {
            private var storage: [Value]

            public init(_ value: Value) { storage = [value] }
        }
    }

    extension Shop.Indirect {
        public var value: Value {
            get { storage[0] }
            set { storage[0] = newValue }
        }
    }

    extension Shop.Indirect {
        public struct Codec: JSON.Coding, Hashable, Sendable {
            public init() {}
        }

        public static var coder: Codec { Codec() }
    }

    extension Shop.Indirect.Codec {
        public typealias Input = JSON.Span.Stream
        public typealias Output = Shop.Indirect<Value>
        public typealias Buffer = [UInt8]
        public typealias Failure = JSON.Error

        public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Shop.Indirect<Value> { .init(try Value.coder.parse(&input)) }

        public func serialize(_ output: borrowing Shop.Indirect<Value>, into buffer: inout [UInt8]) throws(JSON.Error) {
            try Value.coder.serialize(output.value, into: &buffer)
        }
    }

    extension Shop {
        public enum Expandable<Value: Hashable & Sendable & JSON.Coded>: Hashable, Sendable, JSON.Coded {
            case id(String)
            case object(Shop.Indirect<Value>)
        }
    }

    extension Shop.Expandable {
        public struct Codec: JSON.Coding, Hashable, Sendable {
            public init() {}
        }

        public static var coder: Codec { Codec() }
    }

    extension Shop.Expandable.Codec {
        public typealias Input = JSON.Span.Stream
        public typealias Output = Shop.Expandable<Value>
        public typealias Buffer = [UInt8]
        public typealias Failure = JSON.Error

        public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Shop.Expandable<Value> {
            let json = try JSON.coder.parse(&input)
            return json.isString ? .id(try String.coder.parse(json: json)) : .object(.init(try Value.coder.parse(json: json)))
        }

        public func serialize(_ output: borrowing Shop.Expandable<Value>, into buffer: inout [UInt8]) throws(JSON.Error) {
            switch copy output {
            case .id(let id): try String.coder.serialize(id, into: &buffer)
            case .object(let object): try Value.coder.serialize(object.value, into: &buffer)
            }
        }
    }
#endif
