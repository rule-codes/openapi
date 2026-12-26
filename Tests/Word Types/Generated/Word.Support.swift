#if Compiled
    public import Form
    public import JSON
    public import XML

    extension Word {
        public static func read<C: Form::Form.Coding>(_ coder: C, _ node: Form::Form.Node) -> C.Output? {
            var node = node
            do throws(C.Failure) {
                return try coder.parse(&node)
            } catch {
                return nil
            }
        }
    }

    extension Word {
        public static func has(_ json: JSON::JSON, _ keys: [Swift.String]) -> Swift.Bool {
            let present = Swift.Set((json.object ?? []).map(\.key))
            return keys.allSatisfy(present.contains)
        }
    }

    extension Word {
        public struct ChoicesValue<Output>: Swift.Sendable {
            let read: @Sendable (Form::Form.Node) throws(Form::Form.Error) -> Output
            let write: @Sendable (Output, inout Form::Form.Node) throws(Form::Form.Error) -> Void

            public init(
                read: @escaping @Sendable (Form::Form.Node) throws(Form::Form.Error) -> Output,
                write: @escaping @Sendable (Output, inout Form::Form.Node) throws(Form::Form.Error) -> Void
            ) {
                self.read = read
                self.write = write
            }
        }
    }

    extension Word.ChoicesValue: Form::Form.Coding {
        public typealias Input = Form::Form.Node
        public typealias Buffer = Form::Form.Node
        public typealias Failure = Form::Form.Error

        public func parse(_ input: inout Form::Form.Node) throws(Form::Form.Error) -> Output { try read(input) }

        public func serialize(_ output: borrowing Output, into buffer: inout Form::Form.Node) throws(Form::Form.Error) { try write(copy output, &buffer) }
    }

    extension Word {
        public struct AlternativesValue<Output>: Swift.Sendable {
            let read: @Sendable (JSON::JSON) throws(JSON::JSON.Error) -> Output
            let write: @Sendable (Output) throws(JSON::JSON.Error) -> JSON::JSON

            public init(
                read: @escaping @Sendable (JSON::JSON) throws(JSON::JSON.Error) -> Output,
                write: @escaping @Sendable (Output) throws(JSON::JSON.Error) -> JSON::JSON
            ) {
                self.read = read
                self.write = write
            }
        }
    }

    extension Word.AlternativesValue: JSON::JSON.Coding {
        public typealias Input = JSON::JSON.Span.Stream
        public typealias Buffer = [UInt8]
        public typealias Failure = JSON::JSON.Error

        public func parse(_ input: inout JSON::JSON.Span.Stream) throws(JSON::JSON.Error) -> Output { try read(try JSON::JSON.coder.parse(&input)) }

        public func serialize(_ output: borrowing Output, into buffer: inout [UInt8]) throws(JSON::JSON.Error) {
            JSON::JSON.Encode.encode(try write(copy output).value, into: &buffer)
        }
    }

    extension Word {
        public enum ChangeValue<Value: Swift.Hashable & Swift.Sendable>: Swift.Hashable, Swift.Sendable {
            case removed
            case set(Value)
        }
    }

    extension Word.ChangeValue: Form::Form.Coded where Value: Form::Form.Coded {
        public struct Fields: Form::Form.Coding, Swift.Hashable, Swift.Sendable {
            public init() {}
        }

        public static var fields: Fields { Fields() }
    }

    extension Word.ChangeValue.Fields {
        public typealias Input = Form::Form.Node
        public typealias Output = Word.ChangeValue<Value>
        public typealias Buffer = Form::Form.Node
        public typealias Failure = Form::Form.Error

        public var shape: Form::Form.Shape {
            var trail = Form::Form.Shape.Trail()
            return shape(in: &trail)
        }

        public func shape(in trail: inout Form::Form.Shape.Trail) -> Form::Form.Shape { .removable(Value.fields.shape(in: &trail)) }

        public func parse(_ input: inout Form::Form.Node) throws(Form::Form.Error) -> Word.ChangeValue<Value> {
            input == .value("") ? .removed : .set(try Value.fields.parse(&input))
        }

        public func serialize(_ output: borrowing Word.ChangeValue<Value>, into buffer: inout Form::Form.Node) throws(Form::Form.Error) {
            switch copy output {
            case .removed: buffer = .value("")
            case .set(let value): try Value.fields.serialize(value, into: &buffer)
            }
        }
    }

    extension Word {
        public struct LoopedValue<Value: Swift.Hashable & Swift.Sendable & Form::Form.Coded>: Swift.Hashable, Swift.Sendable, Form::Form.Coded {
            private var storage: [Value]

            public init(_ value: Value) { storage = [value] }
        }
    }

    extension Word.LoopedValue {
        public var value: Value {
            get { storage[0] }
            set { storage[0] = newValue }
        }
    }

    extension Word.LoopedValue {
        public struct Fields: Form::Form.Coding, Swift.Hashable, Swift.Sendable {
            public init() {}
        }

        public static var fields: Fields { Fields() }
    }

    extension Word.LoopedValue.Fields {
        public typealias Input = Form::Form.Node
        public typealias Output = Word.LoopedValue<Value>
        public typealias Buffer = Form::Form.Node
        public typealias Failure = Form::Form.Error

        public func parse(_ input: inout Form::Form.Node) throws(Form::Form.Error) -> Word.LoopedValue<Value> { .init(try Value.fields.parse(&input)) }

        public func serialize(_ output: borrowing Word.LoopedValue<Value>, into buffer: inout Form::Form.Node) throws(Form::Form.Error) {
            try Value.fields.serialize(output.value, into: &buffer)
        }
    }

    extension Word {
        public struct NestedValue<Value: Swift.Hashable & Swift.Sendable & XML::XML.Coded>: Swift.Hashable, Swift.Sendable, XML::XML.Coded {
            private var storage: [Value]

            public init(_ value: Value) { storage = [value] }
        }
    }

    extension Word.NestedValue {
        public var value: Value {
            get { storage[0] }
            set { storage[0] = newValue }
        }

        public static var markup: XML::XML.Coder<Self> {
            .init(
                read: { (xml: XML::XML) throws(XML::XML.Error) in Self(try Value.markup.read(xml)) },
                write: { (value: Self, xml: inout XML::XML) throws(XML::XML.Error) in try Value.markup.write(value.value, &xml) }
            )
        }
    }

    extension Word {
        // TRACKING: rule-codes/toolchain-issues#148. Swift 6.4.x crashes on a generic enum with an indirect case in a consumed input.
        public struct IndirectValue<Value: Swift.Hashable & Swift.Sendable & JSON::JSON.Coded>: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            private var storage: [Value]

            public init(_ value: Value) { storage = [value] }
        }
    }

    extension Word.IndirectValue {
        public var value: Value {
            get { storage[0] }
            set { storage[0] = newValue }
        }
    }

    extension Word.IndirectValue {
        public struct Codec: JSON::JSON.Coding, Swift.Hashable, Swift.Sendable {
            public init() {}
        }

        public static var coder: Codec { Codec() }
    }

    extension Word.IndirectValue.Codec {
        public typealias Input = JSON::JSON.Span.Stream
        public typealias Output = Word.IndirectValue<Value>
        public typealias Buffer = [UInt8]
        public typealias Failure = JSON::JSON.Error

        public func parse(_ input: inout JSON::JSON.Span.Stream) throws(JSON::JSON.Error) -> Word.IndirectValue<Value> { .init(try Value.coder.parse(&input)) }

        public func serialize(_ output: borrowing Word.IndirectValue<Value>, into buffer: inout [UInt8]) throws(JSON::JSON.Error) {
            try Value.coder.serialize(output.value, into: &buffer)
        }
    }

    extension Word {
        public enum ExpandableValue<Value: Swift.Hashable & Swift.Sendable & JSON::JSON.Coded>: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            case id(Swift.String)
            case object(Word.IndirectValue<Value>)
        }
    }

    extension Word.ExpandableValue {
        public struct Codec: JSON::JSON.Coding, Swift.Hashable, Swift.Sendable {
            public init() {}
        }

        public static var coder: Codec { Codec() }
    }

    extension Word.ExpandableValue.Codec {
        public typealias Input = JSON::JSON.Span.Stream
        public typealias Output = Word.ExpandableValue<Value>
        public typealias Buffer = [UInt8]
        public typealias Failure = JSON::JSON.Error

        public func parse(_ input: inout JSON::JSON.Span.Stream) throws(JSON::JSON.Error) -> Word.ExpandableValue<Value> {
            let json = try JSON::JSON.coder.parse(&input)
            return json.isString ? .id(try Swift.String.coder.parse(json: json)) : .object(.init(try Value.coder.parse(json: json)))
        }

        public func serialize(_ output: borrowing Word.ExpandableValue<Value>, into buffer: inout [UInt8]) throws(JSON::JSON.Error) {
            switch copy output {
            case .id(let id): try Swift.String.coder.serialize(id, into: &buffer)
            case .object(let object): try Value.coder.serialize(object.value, into: &buffer)
            }
        }
    }
#endif
