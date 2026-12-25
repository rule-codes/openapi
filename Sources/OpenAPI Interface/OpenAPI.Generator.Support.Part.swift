extension OpenAPI.Generator.Support {

    enum Part: CaseIterable {

        case expandable

        case indirect

        case nested

        case change

        case joined

        case alternatives

        case choices

        case has

        case read

        case markup
    }
}

extension OpenAPI.Generator.Support.Part {

    var names: [String] {
        switch self {
        case .expandable: ["Expandable<"]
        case .indirect: ["Indirect<"]
        case .nested: ["Nested<"]
        case .change: ["Change<"]
        case .joined: ["Joined<"]
        case .alternatives: ["Alternatives<"]
        case .choices: ["Choices<"]
        case .has: ["has("]
        case .read: ["read("]
        case .markup: ["markup(of: "]
        }
    }

    func text(_ space: String) -> String {
        switch self {
        case .expandable: Self.expandable(space)
        case .indirect: Self.indirect(space)
        case .nested: Self.nested(space)
        case .change: Self.change(space)
        case .joined: Self.joined(space)
        case .alternatives: Self.alternatives(space)
        case .choices: Self.choices(space)
        case .has: Self.has(space)
        case .read: Self.read(space)
        case .markup: Self.markup(space)
        }
    }

    private static func has(_ space: String) -> String {
        """
        extension \(space) {
            public static func has(_ json: JSON, _ keys: [String]) -> Bool {
                let present = Set((json.object ?? []).map(\\.key))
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

            public static var coder: \(space).Alternatives<Self> {
                .init(
                    read: { (json: JSON) throws(JSON.Error) in Self(try Value.coder.parse(json: json)) },
                    write: { (value: Self) throws(JSON.Error) in try Value.coder.json(value.value) }
                )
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
            public static var coder: \(space).Alternatives<Self> {
                .init(
                    read: { (json: JSON) throws(JSON.Error) in
                        json.isString ? .id(try String.coder.parse(json: json)) : .object(.init(try Value.coder.parse(json: json)))
                    },
                    write: { (value: Self) throws(JSON.Error) in
                        switch value {
                        case .id(let id): .string(id)
                        case .object(let object): try Value.coder.json(object.value)
                        }
                    }
                )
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
            public static var fields: \(space).Choices<Self> {
                .init(
                    read: { (node: Form.Node) throws(Form.Error) in
                        guard case .value(let text) = node else { throw .shape(path: [], expected: "a list joined by commas") }
                        var elements: [Element] = []
                        for part in text.split(separator: ",") {
                            var node = Form.Node.value(String(part))
                            elements.append(try Element.fields.parse(&node))
                        }
                        return Self(elements)
                    },
                    write: { (value: Self, node: inout Form.Node) throws(Form.Error) in
                        var texts: [String] = []
                        for element in value.elements {
                            var written = Form.Node.empty
                            try Element.fields.serialize(element, into: &written)
                            guard case .value(let text) = written else { throw .shape(path: [], expected: "a single value") }
                            texts.append(text)
                        }
                        node = texts.isEmpty ? .empty : .value(texts.joined(separator: ","))
                    }
                )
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
            public static var fields: \(space).Choices<Self> {
                .init(
                    read: { (node: Form.Node) throws(Form.Error) in
                        if node == .value("") { return .removed }
                        var node = node
                        return .set(try Value.fields.parse(&node))
                    },
                    write: { (value: Self, node: inout Form.Node) throws(Form.Error) in
                        switch value {
                        case .removed: node = .value("")
                        case .set(let value): try Value.fields.serialize(value, into: &node)
                        }
                    }
                )
            }
        }

        """
    }
}
