import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Types.Mirror Tests` {

    typealias Shop = `OpenAPI Interface Tests`
}

extension `OpenAPI.Generator.Types.Mirror Tests` {

    @Test
    func `a sensitive property is hidden, and one that may be absent still shows whether it is there`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "required": ["key"],
                 "properties": {"key": {"type": "string", "x-sensitive": true}, "default": {"type": "string", "x-sensitive": true}, "name": {"type": "string"}}}}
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
                        public var key: String
                        public var `default`: String?
                        public var name: String?

                        public init(key: String, default: String? = nil, name: String? = nil) {
                            self.key = key
                            self.`default` = `default`
                            self.name = name
                        }
                    }
                }

                extension Shop.Item: Swift.CustomReflectable {
                    public var customMirror: Swift.Mirror {
                        Swift.Mirror(
                            self,
                            children: [
                                "key": "hidden",
                                "default": `default`.map { _ in "hidden" } as Any,
                                "name": name as Any,
                            ],
                            displayStyle: .struct
                        )
                    }
                }

                """#
        )
    }

    @Test
    func `one sensitive property is a list of one`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object", "required": ["key"], "properties": {"key": {"type": "string", "x-sensitive": true}}}}
            """#
        )

        #expect(text.contains("            children: [\n                \"key\": \"hidden\"\n            ],\n"))
    }

    @Test
    func `a sensitive member of a union is hidden, and so is a value it does not know`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"anyOf": [{"type": "string", "x-sensitive": true}, {"type": "integer"}]}}
            """#
        )

        #expect(
            text.contains(
                "        switch self {\n        case .text: Swift.Mirror(self, children: [\"text\": \"hidden\"], displayStyle: .enum)\n        case .integer(let value): Swift.Mirror(self, children: [\"integer\": value as Any], displayStyle: .enum)\n        case .other: Swift.Mirror(self, children: [\"other\": \"hidden\"], displayStyle: .enum)\n        }\n"
            )
        )
    }

    @Test
    func `a union in a form has a value it does not know only where all its members are plain`() throws {
        let text = try Shop.request(
            #"""
            {"type": "object",
             "properties": {"v": {"anyOf": [{"type": "string", "format": "date", "x-sensitive": true}, {"type": "object", "properties": {"a": {"type": "string"}}}]},
                 "w": {"anyOf": [{"type": "integer", "x-sensitive": true}, {"type": "boolean"}]}}}
            """#
        )

        #expect(
            text.contains(
                "        case .text: Swift.Mirror(self, children: [\"text\": \"hidden\"], displayStyle: .enum)\n        case .object(let value): Swift.Mirror(self, children: [\"object\": value as Any], displayStyle: .enum)\n        }\n"
            )
        )
        #expect(
            text.contains(
                "        case .integer: Swift.Mirror(self, children: [\"integer\": \"hidden\"], displayStyle: .enum)\n        case .flag(let value): Swift.Mirror(self, children: [\"flag\": value as Any], displayStyle: .enum)\n        case .other: Swift.Mirror(self, children: [\"other\": \"hidden\"], displayStyle: .enum)\n        }\n"
            )
        )
    }

    @Test
    func `the other keys of an object are hidden where their type is sensitive`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "required": ["kind", "key"],
                 "properties": {"kind": {"type": "string", "enum": ["a"]}, "key": {"type": "string", "enum": ["a"], "x-sensitive": true}},
                 "additionalProperties": {"type": "string", "x-sensitive": true}}}
            """#
        )

        #expect(text.contains("            children: [\n                \"additional\": \"hidden\"\n            ],\n"))
    }
}
