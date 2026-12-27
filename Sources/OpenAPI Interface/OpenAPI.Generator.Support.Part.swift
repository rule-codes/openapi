extension OpenAPI.Generator.Support {

    enum Part: CaseIterable {

        case expandable

        case indirect

        case nested

        case looped

        case change

        case joined

        case encoded

        case alternatives

        case choices

        case has

        case read

        case markup
    }
}

extension OpenAPI.Generator.Support.Part {

    var type: String? {
        switch self {
        case .expandable: "Expandable"
        case .indirect: "Indirect"
        case .nested: "Nested"
        case .looped: "Looped"
        case .change: "Change"
        case .joined: "Joined"
        case .encoded: "Encoded"
        case .alternatives: "Alternatives"
        case .choices: "Choices"
        case .has, .read, .markup: nil
        }
    }

    var function: String { self == .has ? "has(" : self == .read ? "read(" : "markup(of: " }

    func text(_ space: String) -> String {
        switch self {
        case .expandable: Self.expandable(space)
        case .indirect: Self.indirect(space)
        case .nested: Self.nested(space)
        case .looped: Self.looped(space)
        case .change: Self.change(space)
        case .joined: Self.joined(space)
        case .encoded: Self.encoded(space)
        case .alternatives: Self.alternatives(space)
        case .choices: Self.choices(space)
        case .has: Self.has(space)
        case .read: Self.read(space)
        case .markup: Self.markup(space)
        }
    }

    private static func encoded(_ space: String) -> String {
        """
        extension \(space) {
            public struct Encoded<Value: JSON.Coded & Hashable & Sendable>: Hashable, Sendable {
                public var value: Value

                public init(_ value: Value) { self.value = value }
            }
        }

        extension \(space).Encoded: Form.Coded {
            public struct Fields: Form.Coding, Hashable, Sendable {
                public init() {}
            }

            public static var fields: Fields { Fields() }
        }

        extension \(space).Encoded.Fields {
            public typealias Input = Form.Node
            public typealias Output = \(space).Encoded<Value>
            public typealias Buffer = Form.Node
            public typealias Failure = Form.Error

            public var shape: Form.Shape { String.fields.shape }

            public func parse(_ input: inout Form.Node) throws(Form.Error) -> \(space).Encoded<Value> {
                guard case .value(let text) = input else { throw .shape(path: [], expected: "a text of JSON") }
                do throws(JSON.Error) {
                    return .init(try Value(jsonString: text))
                } catch {
                    throw .invalid(path: [], value: text, expected: "\\(Value.self)")
                }
            }

            public func serialize(_ output: borrowing \(space).Encoded<Value>, into buffer: inout Form.Node) throws(Form.Error) {
                var bytes: [UInt8] = []
                JSON.Encode.encode(output.value.json.value, into: &bytes)
                buffer = .value(String(decoding: bytes, as: UTF8.self))
            }
        }

        """
    }

    private static func has(_ space: String) -> String {
        """
        extension \(space) {
            public static func has(_ json: JSON, _ keys: [String]) -> Bool {
                let present = Swift.Set((json.object ?? []).map(\\.key))
                return keys.allSatisfy(present.contains)
            }
        }

        """
    }

    private static func read(_ space: String) -> String {
        """
        extension \(space) {
            public static func read<C: Form.Coding>(_ coder: C, _ node: Form.Node) -> C.Output? {
                var node = node
                do throws(C.Failure) {
                    return try coder.parse(&node)
                } catch {
                    return nil
                }
            }
        }

        """
    }

    private static func indirect(_ space: String) -> String {
        """
        extension \(space) {
            // TRACKING: rule-codes/toolchain-issues#148. Swift 6.4.x crashes on a generic enum with an indirect case in a consumed input.
            public struct Indirect<Value: Hashable & Sendable & JSON.Coded>: Hashable, Sendable, JSON.Coded {
                private var storage: [Value]

                public init(_ value: Value) { storage = [value] }
            }
        }

        extension \(space).Indirect {
            public var value: Value {
                get { storage[0] }
                set { storage[0] = newValue }
            }
        }

        extension \(space).Indirect {
            public struct Codec: JSON.Coding, Hashable, Sendable {
                public init() {}
            }

            public static var coder: Codec { Codec() }
        }

        extension \(space).Indirect.Codec {
            public typealias Input = JSON.Span.Stream
            public typealias Output = \(space).Indirect<Value>
            public typealias Buffer = [UInt8]
            public typealias Failure = JSON.Error

            public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> \(space).Indirect<Value> { .init(try Value.coder.parse(&input)) }

            public func serialize(_ output: borrowing \(space).Indirect<Value>, into buffer: inout [UInt8]) throws(JSON.Error) {
                try Value.coder.serialize(output.value, into: &buffer)
            }
        }

        """
    }

    private static func nested(_ space: String) -> String {
        """
        extension \(space) {
            public struct Nested<Value: Hashable & Sendable & XML.Coded>: Hashable, Sendable, XML.Coded {
                private var storage: [Value]

                public init(_ value: Value) { storage = [value] }
            }
        }

        extension \(space).Nested {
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

        """
    }

    private static func looped(_ space: String) -> String {
        """
        extension \(space) {
            public struct Looped<Value: Hashable & Sendable & Form.Coded>: Hashable, Sendable, Form.Coded {
                private var storage: [Value]

                public init(_ value: Value) { storage = [value] }
            }
        }

        extension \(space).Looped {
            public var value: Value {
                get { storage[0] }
                set { storage[0] = newValue }
            }
        }

        extension \(space).Looped {
            public struct Fields: Form.Coding, Hashable, Sendable {
                public init() {}
            }

            public static var fields: Fields { Fields() }
        }

        extension \(space).Looped.Fields {
            public typealias Input = Form.Node
            public typealias Output = \(space).Looped<Value>
            public typealias Buffer = Form.Node
            public typealias Failure = Form.Error

            public func parse(_ input: inout Form.Node) throws(Form.Error) -> \(space).Looped<Value> { .init(try Value.fields.parse(&input)) }

            public func serialize(_ output: borrowing \(space).Looped<Value>, into buffer: inout Form.Node) throws(Form.Error) {
                try Value.fields.serialize(output.value, into: &buffer)
            }
        }

        """
    }

    private static func markup(_ space: String) -> String {
        """
        extension \(space) {
            public static func markup<Value: Form.Coded & Sendable>(of _: Value.Type) -> XML.Coder<Value> {
                .init(
                    text: { (text: String) throws(XML.Error) in
                        var node = Form.Node.value(text)
                        do throws(Form.Error) {
                            return try Value.fields.parse(&node)
                        } catch {
                            throw .typeMismatch(expected: "\\(Value.self)", got: text)
                        }
                    },
                    write: { (value: Value) throws(XML.Error) in
                        var node = Form.Node.empty
                        do throws(Form.Error) {
                            try Value.fields.serialize(value, into: &node)
                        } catch {
                            throw .typeMismatch(expected: "\\(Value.self)", got: "a value that has no text")
                        }
                        guard case .value(let text) = node else { return "" }
                        return text
                    }
                )
            }
        }

        """
    }

    private static func expandable(_ space: String) -> String {
        """
        extension \(space) {
            public enum Expandable<Value: Hashable & Sendable & JSON.Coded>: Hashable, Sendable, JSON.Coded {
                case id(String)
                case object(\(space).Indirect<Value>)
            }
        }

        extension \(space).Expandable {
            public struct Codec: JSON.Coding, Hashable, Sendable {
                public init() {}
            }

            public static var coder: Codec { Codec() }
        }

        extension \(space).Expandable.Codec {
            public typealias Input = JSON.Span.Stream
            public typealias Output = \(space).Expandable<Value>
            public typealias Buffer = [UInt8]
            public typealias Failure = JSON.Error

            public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> \(space).Expandable<Value> {
                let json = try JSON.coder.parse(&input)
                return json.isString ? .id(try String.coder.parse(json: json)) : .object(.init(try Value.coder.parse(json: json)))
            }

            public func serialize(_ output: borrowing \(space).Expandable<Value>, into buffer: inout [UInt8]) throws(JSON.Error) {
                switch copy output {
                case .id(let id): try String.coder.serialize(id, into: &buffer)
                case .object(let object): try Value.coder.serialize(object.value, into: &buffer)
                }
            }
        }

        """
    }

    private static func alternatives(_ space: String) -> String {
        """
        extension \(space) {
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

        extension \(space).Alternatives: JSON.Coding {
            public typealias Input = JSON.Span.Stream
            public typealias Buffer = [UInt8]
            public typealias Failure = JSON.Error

            public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Output { try read(try JSON.coder.parse(&input)) }

            public func serialize(_ output: borrowing Output, into buffer: inout [UInt8]) throws(JSON.Error) {
                JSON.Encode.encode(try write(copy output).value, into: &buffer)
            }
        }

        """
    }

    private static func choices(_ space: String) -> String {
        """
        extension \(space) {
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

        extension \(space).Choices: Form.Coding {
            public typealias Input = Form.Node
            public typealias Buffer = Form.Node
            public typealias Failure = Form.Error

            public func parse(_ input: inout Form.Node) throws(Form.Error) -> Output { try read(input) }

            public func serialize(_ output: borrowing Output, into buffer: inout Form.Node) throws(Form.Error) { try write(copy output, &buffer) }
        }

        """
    }

    private static func joined(_ space: String) -> String {
        """
        extension \(space) {
            public struct Joined<Element: Hashable & Sendable & Form.Coded>: Hashable, Sendable, ExpressibleByArrayLiteral {
                public var elements: [Element]

                public init(_ elements: [Element]) { self.elements = elements }

                public init(arrayLiteral elements: Element...) { self.elements = elements }
            }
        }

        extension \(space).Joined: Form.Coded {
            public struct Fields: Form.Coding, Hashable, Sendable {
                public init() {}
            }

            public static var fields: Fields { Fields() }
        }

        extension \(space).Joined.Fields {
            public typealias Input = Form.Node
            public typealias Output = \(space).Joined<Element>
            public typealias Buffer = Form.Node
            public typealias Failure = Form.Error

            public var shape: Form.Shape { .array(Element.fields.shape, .joined(by: ",")) }

            public func parse(_ input: inout Form.Node) throws(Form.Error) -> \(space).Joined<Element> {
                guard case .value(let text) = input else { throw .shape(path: [], expected: "a list joined by commas") }
                var elements: [Element] = []
                for part in text.split(separator: ",") {
                    var node = Form.Node.value(String(part))
                    elements.append(try Element.fields.parse(&node))
                }
                return .init(elements)
            }

            public func serialize(_ output: borrowing \(space).Joined<Element>, into buffer: inout Form.Node) throws(Form.Error) {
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

        """
    }

    private static func change(_ space: String) -> String {
        """
        extension \(space) {
            public enum Change<Value: Hashable & Sendable>: Hashable, Sendable {
                case removed
                case set(Value)
            }
        }

        extension \(space).Change: Form.Coded where Value: Form.Coded {
            public struct Fields: Form.Coding, Hashable, Sendable {
                public init() {}
            }

            public static var fields: Fields { Fields() }
        }

        extension \(space).Change.Fields {
            public typealias Input = Form.Node
            public typealias Output = \(space).Change<Value>
            public typealias Buffer = Form.Node
            public typealias Failure = Form.Error

            public var shape: Form.Shape {
                var trail = Form.Shape.Trail()
                return shape(in: &trail)
            }

            public func shape(in trail: inout Form.Shape.Trail) -> Form.Shape { .removable(Value.fields.shape(in: &trail)) }

            public func parse(_ input: inout Form.Node) throws(Form.Error) -> \(space).Change<Value> {
                input == .value("") ? .removed : .set(try Value.fields.parse(&input))
            }

            public func serialize(_ output: borrowing \(space).Change<Value>, into buffer: inout Form.Node) throws(Form.Error) {
                switch copy output {
                case .removed: buffer = .value("")
                case .set(let value): try Value.fields.serialize(value, into: &buffer)
                }
            }
        }

        """
    }
}
