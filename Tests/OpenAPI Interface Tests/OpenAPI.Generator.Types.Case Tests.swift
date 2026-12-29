import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Types.Case Tests` {

    typealias Shop = `OpenAPI Interface Tests`
}

extension `OpenAPI.Generator.Types.Case Tests` {

    @Test
    func `words that differ only in capitals stay apart, and other becomes a value of its own`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "properties": {"s": {"type": "string", "enum": ["a", "B c", "other"]},
                     "t": {"type": "string", "enum": ["x", "y"]},
                     "u": {"type": "string", "enum": ["x", ""]},
                     "v": {"type": "string", "enum": ["x", "X"]}}}}
            """#
        )

        #expect(
            text
                == #"""
                public import JSON
                public import JSON_Macros

                extension Shop {
                    @Coded(keys: .snake, nulls: .omitted)
                    public struct Item: Hashable, Sendable, JSON.Coded {
                        public var s: Shop.Item.S?
                        public var t: Shop.Item.T?
                        public var u: String?
                        public var v: String?

                        public init(s: Shop.Item.S? = nil, t: Shop.Item.T? = nil, u: String? = nil, v: String? = nil) {
                            self.s = s
                            self.t = t
                            self.u = u
                            self.v = v
                        }
                    }
                }

                extension Shop.Item.S {
                    public init(rawValue: String) {
                        self =
                            switch rawValue {
                            case "a": .a
                            case "B c": .bC
                            case "other": .other
                            default: .otherValue(rawValue)
                            }
                    }

                    public var rawValue: String { description }

                    public var description: String {
                        switch self {
                        case .a: "a"
                        case .bC: "B c"
                        case .other: "other"
                        case .otherValue(let value): value
                        }
                    }
                }

                extension Shop.Item.T {
                    public init(rawValue: String) {
                        self =
                            switch rawValue {
                            case "x": .x
                            case "y": .y
                            default: .other(rawValue)
                            }
                    }

                    public var rawValue: String { description }

                    public var description: String {
                        switch self {
                        case .x: "x"
                        case .y: "y"
                        case .other(let value): value
                        }
                    }
                }

                extension Shop.Item {
                    public enum S: Hashable, Sendable, JSON.Coded, RawRepresentable, CustomStringConvertible {
                        case a
                        case bC
                        case other
                        case otherValue(String)
                    }
                }

                extension Shop.Item {
                    public enum T: Hashable, Sendable, JSON.Coded, RawRepresentable, CustomStringConvertible {
                        case x
                        case y
                        case other(String)
                    }
                }

                """#
        )
    }
}

extension `OpenAPI.Generator.Types.Case Tests` {

    private static func cases(_ schema: String, kept: OpenAPI.Map<OpenAPI.Map<String>>) throws -> OpenAPI.Map<OpenAPI.Map<String>> {
        try Shop.output(
            paths: ##"{"/item": {"get": \##(Shop.operation(reply: ##"{"$ref": "#/components/schemas/Item"}"##))}}"##,
            schemas: #"{"Item": \#(schema)}"#,
            record: .init(cases: kept)
        ).record.cases
    }

    @Test
    func `a recorded case that is no name, or that the type needs itself, is not kept`() throws {
        let union = #"{"anyOf": [{"type": "string"}, {"type": "integer"}]}"#
        #expect(try Self.cases(union, kept: ["Shop.Item": ["string": "not ok", "integer": "coder"]]) == ["Shop.Item": ["string": "text", "integer": "integer"]])
        #expect(try Self.cases(union, kept: ["Shop.Item": ["string": "word", "integer": "word"]]) == ["Shop.Item": ["string": "word", "integer": "integer"]])
    }

    @Test(arguments: [("first", "first"), ("not ok", "a"), ("coder", "a")])
    func `the case of a fixed value keeps its recorded name where that is one`(kept: String, name: String) throws {
        let object = #"{"type": "object", "required": ["kind"], "properties": {"kind": {"type": "string", "enum": ["a"]}}}"#
        #expect(try Self.cases(object, kept: ["Shop.Item.Kind": ["a": kept]]) == ["Shop.Item.Kind": ["a": name]])
    }

    @Test
    func `a fixed value that the type needs itself gets another name`() throws {
        let object = #"{"type": "object", "required": ["kind"], "properties": {"kind": {"type": "string", "enum": ["coder"]}}}"#
        #expect(try Self.cases(object, kept: [:]) == ["Shop.Item.Kind": ["coder": "coderValue"]])
    }

    @Test
    func `a member is recorded under what it is, with a number where another is the same`() throws {
        let members = [
            #"{"type": "object", "required": ["a", "b"], "properties": {"b": {"type": "string", "enum": ["x"]}, "a": {"type": "boolean", "enum": [true]}}}"#,
            #"{"type": "object", "required": ["c"], "properties": {"c": {"type": "boolean", "enum": [false]}}}"#,
            #"{"type": "object", "properties": {"d": {"type": "string"}}}"#, #"{"type": "object", "properties": {"e": {"type": "string"}}}"#,
            #"{"type": "string"}"#, #"{"type": "string", "enum": ["one"]}"#, #"{"type": "string", "enum": ["p", "q"]}"#,
            #"{"type": "string", "format": "date"}"#, #"{"type": "string", "enum": [null]}"#, #"{"type": "array", "items": {"type": "integer"}}"#,
            #"{"type": "array"}"#, #"{"type": "integer"}"#, #"{"type": "number"}"#, #"{"type": "boolean"}"#,
        ]
        let cases = try Self.cases(#"{"anyOf": [\#(members.joined(separator: ", ")), {"type": "array", "items": {}}]}"#, kept: [:])
        #expect(
            cases["Shop.Item"]?.names == [
                "object(a=true,b=x)", "object(c=false)", "object", "object 2", "string", "string(one)", "string(enum)", "string(date)", "string()",
                "integer[]", "array", "integer", "number", "boolean", "any[]",
            ]
        )
    }
}
