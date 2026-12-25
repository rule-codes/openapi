extension OpenAPI.Generator {

    struct Support {

        let profile: Profile

        init(_ profile: Profile) {
            self.profile = profile
        }
    }
}

extension OpenAPI.Generator.Support {

    static func imports(for text: String) -> String {
        let bytes = text.contains("[Byte]") ? "public import Byte\n" : ""
        let multipart =
            text.contains("HTTP.Body.multipart(") || text.contains("HTTP.Body.Multipart.")
            ? "public import HTTP_Router_Multipart\n" : ""
        let replies = text.contains("HTTP.Reply.") ? "public import HTTP_Router_Reply\n" : ""
        return """
            \(bytes)public import Coder
            import Coder_Macros
            public import Form
            public import Form_Macros
            public import HTTP
            public import HTTP_Router
            import HTTP_Router_Form
            public import HTTP_Router_Interface
            public import HTTP_Router_JSON
            \(multipart)\(replies)public import IETF_RFC_9110
            public import Interface
            public import JSON
            public import JSON_Macros

            """
    }

    var text: String {
        """
        \(Self.imports(for: ""))
        extension \(profile.namespace) {
            public static func has(_ json: JSON, _ keys: [String]) -> Bool {
                let present = Set((json.object ?? []).map(\\.key))
                return keys.allSatisfy(present.contains)
            }
            public static func read<C: Form.Coding>(_ coder: C, _ node: Form.Node) -> C.Output? {
                var node = node
                return try? coder.parse(&node)
            }
            public enum Indirect<Value: Hashable & Sendable & JSON.Coded>: Hashable, Sendable, JSON.Coded {
                indirect case value(Value)
                public static var coder: \(profile.namespace).Alternatives<Self> {
                    .init(
                        read: { (json: JSON) throws(JSON.Error) in .value(try Value.coder.parse(json: json)) },
                        write: { (value: Self) throws(JSON.Error) in switch value { case .value(let value): try Value.coder.json(value) } }
                    )
                }
            }
            public enum Expandable<Value: Hashable & Sendable & JSON.Coded>: Hashable, Sendable, JSON.Coded {
                case id(String)
                indirect case object(Value)
                public static var coder: \(profile.namespace).Alternatives<Self> {
                    .init(
                        read: { (json: JSON) throws(JSON.Error) in json.isString ? .id(try String.coder.parse(json: json)) : .object(try Value.coder.parse(json: json)) },
                        write: { (value: Self) throws(JSON.Error) in switch value { case .id(let id): .string(id); case .object(let value): try Value.coder.json(value) } }
                    )
                }
            }
            public enum Change<Value: Hashable & Sendable>: Hashable, Sendable {
                case removed
                case set(Value)
            }
            public struct Alternatives<Output> {
                let read: @Sendable (JSON) throws(JSON.Error) -> Output
                let write: @Sendable (Output) throws(JSON.Error) -> JSON
                public init(read: @escaping @Sendable (JSON) throws(JSON.Error) -> Output, write: @escaping @Sendable (Output) throws(JSON.Error) -> JSON) { self.read = read; self.write = write }
            }
        }
        extension \(profile.namespace).Alternatives: JSON.Coding {
            public typealias Input = JSON.Span.Stream
            public typealias Buffer = [UInt8]
            public typealias Failure = JSON.Error
            public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Output { try read(try JSON.coder.parse(&input)) }
            public func serialize(_ output: borrowing Output, into buffer: inout [UInt8]) throws(JSON.Error) { JSON.Encode.encode(try write(copy output).value, into: &buffer) }
        }

        extension \(profile.namespace) {
            public struct Choices<Output> {
                let read: @Sendable (Form.Node) throws(Form.Error) -> Output
                let write: @Sendable (Output, inout Form.Node) throws(Form.Error) -> Void
                public init(read: @escaping @Sendable (Form.Node) throws(Form.Error) -> Output, write: @escaping @Sendable (Output, inout Form.Node) throws(Form.Error) -> Void) { self.read = read; self.write = write }
            }
        }
        extension \(profile.namespace).Choices: Form.Coding {
            public typealias Input = Form.Node
            public typealias Buffer = Form.Node
            public typealias Failure = Form.Error
            public func parse(_ input: inout Form.Node) throws(Form.Error) -> Output { try read(input) }
            public func serialize(_ output: borrowing Output, into buffer: inout Form.Node) throws(Form.Error) { try write(copy output, &buffer) }
        }
        extension \(profile.namespace).Change: Form.Coded where Value: Form.Coded {
            public static var fields: \(profile.namespace).Choices<Self> {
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
