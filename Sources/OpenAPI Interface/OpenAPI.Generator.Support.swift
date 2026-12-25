extension OpenAPI.Generator {

    struct Support {

        let profile: Profile

        let origins: [String]

        init(_ profile: Profile, origins: [String]) {
            self.profile = profile
            self.origins = origins
        }
    }
}

extension OpenAPI.Generator.Support {

    static func file(_ text: String, codes: Bool = false) -> String {
        let imports = imports(for: text, codes: codes)
        return imports.isEmpty ? text : imports + "\n" + text
    }

    private static func imports(for text: String, codes: Bool) -> String {
        let has = { (part: String) in text.contains(part) }
        let isContract = has("@Interface(")
        let hasMultipart = has("HTTP.Body.multipart(") || has("HTTP.Body.Multipart.")
        let readsReply = text.ranges(of: "HTTP.Operation {").count > text.ranges(of: "public static var reply:").count
        let writesReply = has("HTTP.Reply.JSON")
        let isJSON = has("HTTP.Body.json(") || readsReply || writesReply
        let hasHeaders = has("HTTP.Header.Record")
        let hasMedia = has("HTTP.Body.Media")
        let namesJSON = text.replacing("HTTP.Reply.JSON", with: "").split { !($0.isLetter || $0.isNumber || $0 == "_") }.contains("JSON")
        let imports: [(module: String, isPublic: Bool, isUsed: Bool)] = [
            ("Byte", true, has("[Byte]")),
            ("Coder", true, has("Coder::Coder.Text<")),
            ("Coder_Macros", false, has("@Named(") || has("@Absent(")),
            ("Form", true, has("Form.") || ["String", "Int64", "Double", "Bool"].contains { has(".Joined<\($0)>") }),
            ("Form_Macros", true, has("@Form(")),
            ("HTTP", true, has("HTTP.")),
            (
                "HTTP_Router", hasMultipart || hasHeaders || hasMedia,
                hasMultipart || hasHeaders || hasMedia || has("HTTP.Body.Coded(") || has("HTTP.Segment.Value<")
                    || has("HTTP.Segments.Reserved<") || has("HTTP.Segments.Address<")
                    || has("HTTP.Target.Origin(") || has("HTTP.Query.Pair(")
                    || has("HTTP.Header.Exact<") || has("HTTP.Reply.Cases<")
            ),
            ("HTTP_Router_Form", hasHeaders, hasHeaders || has("HTTP.Body.form(") || has("HTTP.Query.form(") || has("HTTP.Segment.form(")),
            ("HTTP_Router_Interface", true, isContract),
            ("HTTP_Router_JSON", readsReply || writesReply, isJSON),
            ("HTTP_Router_Multipart", true, hasMultipart),
            ("HTTP_Router_Reply", true, has("HTTP.Reply.")),
            ("IETF_RFC_9110", has("HTTP.Header.Form<"), has("@HTTP.Route<") || has("HTTP.Header.Exact<")),
            ("Interface", true, isContract),
            ("JSON", codes || namesJSON, isJSON || namesJSON),
            ("JSON_Macros", true, has("@Coded(")),
        ]
        let isRead = isJSON || has("@Coded(") || has(".coder")
        let isForm = has("@Form(") || has("HTTP.Segment.form(") || has(".fields")
        var stated: [String: Bool] = [:]
        for format in OpenAPI.Generator.Format.allCases where has(format.type) {
            guard let modules = format.modules else { continue }
            stated[modules.type] = true
            if isRead { stated[modules.json] = false }
            if isForm { stated[modules.form] = false }
        }
        let all = imports.filter(\.isUsed).map { (module: $0.module, isPublic: $0.isPublic) } + stated.sorted { $0.key < $1.key }.map { (module: $0.key, isPublic: $0.value) }
        return all.reduce(into: "") { lines, line in
            lines += "\(line.isPublic ? "public " : "")import \(line.module)\n"
        }
    }

    private var named: String {
        guard !origins.isEmpty else { return "" }
        let list = origins.map(OpenAPI.Generator.Name.literal).joined(separator: ", ")
        return "extension \(profile.namespace) {\n    public static let origins: [String] = [\(list)]\n}\n\n"
    }

    var text: String {
        """
        public import Coder
        public import Form
        public import JSON

        \(named)extension \(profile.namespace) {
            public static func has(_ json: JSON, _ keys: [String]) -> Bool {
                let present = Set((json.object ?? []).map(\\.key))
                return keys.allSatisfy(present.contains)
            }
            public static func read<C: Form.Coding>(_ coder: C, _ node: Form.Node) -> C.Output? {
                var node = node
                return try? coder.parse(&node)
            }
            // TRACKING: rule-codes/toolchain-issues#148. Swift 6.4.x crashes on a generic enum with an indirect case in a consumed input.
            public struct Indirect<Value: Hashable & Sendable & JSON.Coded>: Hashable, Sendable, JSON.Coded {
                private var storage: [Value]
                public init(_ value: Value) { storage = [value] }
                public var value: Value {
                    get { storage[0] }
                    set { storage[0] = newValue }
                }
                public static var coder: \(profile.namespace).Alternatives<Self> {
                    .init(
                        read: { (json: JSON) throws(JSON.Error) in Self(try Value.coder.parse(json: json)) },
                        write: { (value: Self) throws(JSON.Error) in try Value.coder.json(value.value) }
                    )
                }
            }
            public enum Expandable<Value: Hashable & Sendable & JSON.Coded>: Hashable, Sendable, JSON.Coded {
                case id(String)
                case object(\(profile.namespace).Indirect<Value>)
                public static var coder: \(profile.namespace).Alternatives<Self> {
                    .init(
                        read: { (json: JSON) throws(JSON.Error) in json.isString ? .id(try String.coder.parse(json: json)) : .object(.init(try Value.coder.parse(json: json))) },
                        write: { (value: Self) throws(JSON.Error) in switch value { case .id(let id): .string(id); case .object(let object): try Value.coder.json(object.value) } }
                    )
                }
            }
            public struct Joined<Element: Hashable & Sendable & Form.Coded>: Hashable, Sendable, ExpressibleByArrayLiteral {
                public var elements: [Element]
                public init(_ elements: [Element]) { self.elements = elements }
                public init(arrayLiteral elements: Element...) { self.elements = elements }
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
        extension \(profile.namespace).Joined: Form.Coded {
            public static var fields: \(profile.namespace).Choices<Self> {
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
