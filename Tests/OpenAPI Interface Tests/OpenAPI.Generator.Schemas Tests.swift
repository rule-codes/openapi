import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Schemas Tests` {

    typealias Shop = `OpenAPI Interface Tests`
}

extension `OpenAPI.Generator.Schemas Tests` {

    @Test
    func `an xml that is no object says nothing`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object", "properties": {"Id": {"type": "string", "xml": true}}}}
            """#,
            as: "application/xml"
        )

        #expect(text.contains(#"try XML.Member("Id", String.markup)"#))
    }

    @Test
    func `a part that holds itself in a choice adds what the other parts have`() throws {
        let text = try Shop.item(
            ##"""
            {"Item": {"type": "object", "properties": {"id": {"type": "string"}}, "anyOf": [{"$ref": "#/components/schemas/Node"}]},
             "Node": {"anyOf": [{"$ref": "#/components/schemas/Node"}, {"type": "object", "properties": {"name": {"type": "string"}}}]}}
            """##
        )

        #expect(text.contains("public var id: String?\n        public var name: String?\n"))
        #expect(text.contains("public init(id: String? = nil, name: String? = nil)"))
    }

    @Test
    func `a type that is a choice with itself keeps its properties`() throws {
        let text = try Shop.item(
            ##"""
            {"Item": {"type": "object",
                 "properties": {"id": {"type": "string"}},
                 "anyOf": [{"$ref": "#/components/schemas/Item"}, {"type": "object", "required": ["name"], "properties": {"name": {"type": "string"}}}]}}
            """##
        )

        #expect(text.contains("public init(id: String? = nil, name: String? = nil)"))
    }

    @Test
    func `a property that the objects of a choice each describe holds what all of them say`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "required": ["id"],
                 "properties": {"id": {"type": "string"}},
                 "anyOf": [{"type": "object",
                         "required": ["at", "count", "kind", "seen", "same"],
                         "properties": {"id": {"type": "string"},
                             "at": {"type": "string", "format": "date-time"},
                             "state": {"type": "string", "enum": ["a", "b"]},
                             "word": {"type": "string", "enum": ["a", "b"]},
                             "count": {"type": "integer"},
                             "kind": {"type": "string"},
                             "seen": {"type": ["string", "null"]},
                             "same": {"type": "string"},
                             "key": {"type": "string"}}},
                     {"type": "object",
                         "required": ["at", "count", "kind", "seen", "same"],
                         "properties": {"id": {"type": "string"},
                             "at": {"type": "string", "format": "date-time", "description": "x"},
                             "state": {"type": "string", "enum": ["b", "c"]},
                             "word": {"type": "string"},
                             "count": {"type": "integer", "description": "y"},
                             "kind": {"type": "integer"},
                             "seen": {"type": "string"},
                             "same": {"type": "string"}}},
                     {"type": "object",
                         "required": ["at", "count", "kind", "seen", "same"],
                         "properties": {"at": {"type": "string", "format": "date-time"},
                             "count": {"type": "integer"},
                             "kind": {"type": "boolean"},
                             "seen": {"type": "string"},
                             "same": {"type": "string"}}},
                     {"type": "object",
                         "required": ["at", "count", "kind", "seen", "same"],
                         "properties": {"at": {"type": "string", "format": "date-time"},
                             "count": {"type": "integer"},
                             "kind": {"type": "integer"},
                             "seen": {"type": "string"},
                             "same": {"type": "string"}}}]}}
            """#
        )

        #expect(
            text
                == #"""
                public import Coder
                public import JSON
                public import JSON_Macros
                public import IETF_RFC_3339
                import JSON_IETF_RFC_3339

                extension Shop {
                    @Coded(keys: .snake, nulls: .omitted)
                    public struct Item: Hashable, Sendable, JSON.Coded {
                        public var id: String
                        public var at: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>
                        public var count: Int64
                        public var kind: Shop.Item.Kind
                        public var same: String
                        public var state: Shop.Item.State?
                        public var word: String?
                        public var seen: String?
                        public var key: String?

                        public init(id: String, at: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>, count: Int64, kind: Shop.Item.Kind, same: String, state: Shop.Item.State? = nil, word: String? = nil, seen: String? = nil, key: String? = nil) {
                            self.id = id
                            self.at = at
                            self.count = count
                            self.kind = kind
                            self.same = same
                            self.state = state
                            self.word = word
                            self.seen = seen
                            self.key = key
                        }
                    }
                }

                extension Shop.Item.State {
                    public init(rawValue: String) {
                        self =
                            switch rawValue {
                            case "a": .a
                            case "b": .b
                            case "c": .c
                            default: .other(rawValue)
                            }
                    }

                    public var rawValue: String { description }

                    public var description: String {
                        switch self {
                        case .a: "a"
                        case .b: "b"
                        case .c: "c"
                        case .other(let value): value
                        }
                    }
                }

                extension Shop.Item.Kind {
                    public static var coder: Shop.Alternatives<Self> {
                        .init(
                            read: { (json: JSON) throws(JSON.Error) in
                                if json.isString { return .text(try String.coder.parse(json: json)) }
                                if json.isNumber { return .integer(try Int64.coder.parse(json: json)) }
                                if json.isBool { return .flag(try Bool.coder.parse(json: json)) }
                                return .other(json)
                            },
                            write: { (value: Self) throws(JSON.Error) in
                                switch value {
                                case .text(let value): try String.coder.json(value)
                                case .integer(let value): try Int64.coder.json(value)
                                case .flag(let value): try Bool.coder.json(value)
                                case .other(let value): value
                                }
                            }
                        )
                    }
                }

                extension Shop.Item {
                    public enum State: Hashable, Sendable, JSON.Coded, RawRepresentable, CustomStringConvertible {
                        case a
                        case b
                        case c
                        case other(String)
                    }
                }

                extension Shop.Item {
                    public enum Kind: Hashable, Sendable, JSON.Coded {
                        indirect case text(String)
                        indirect case integer(Int64)
                        indirect case flag(Bool)
                        case other(JSON)
                    }
                }

                """#
        )
    }

    @Test
    func `a property of two parts holds the properties of both, and may be null where one says so`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"allOf": [{"type": "object",
                         "required": ["a", "b", "c"],
                         "properties": {"a": {"type": "object", "properties": {"x": {"type": "string"}}, "nullable": true},
                             "b": {"type": "object", "properties": {"x": {"type": "string"}}},
                             "c": {"type": "object", "properties": {"x": {"type": "string"}}}}},
                     {"type": "object",
                         "properties": {"a": {"type": "object", "properties": {"y": {"type": "string"}}},
                             "b": {"type": ["object", "null"], "properties": {"y": {"type": "string"}}},
                             "c": {"type": "object", "properties": {"y": {"type": "string"}}}}}]}}
            """#
        )

        #expect(
            text
                == #"""
                public import JSON
                public import JSON_Macros

                extension Shop {
                    @Coded(keys: .snake)
                    public struct Item: Hashable, Sendable, JSON.Coded {
                        public var c: Shop.Item.C
                        public var a: Shop.Item.A?
                        public var b: Shop.Item.B?

                        public init(c: Shop.Item.C, a: Shop.Item.A? = nil, b: Shop.Item.B? = nil) {
                            self.c = c
                            self.a = a
                            self.b = b
                        }
                    }
                }

                extension Shop.Item {
                    @Coded(keys: .snake, nulls: .omitted)
                    public struct A: Hashable, Sendable, JSON.Coded {
                        public var x: String?
                        public var y: String?

                        public init(x: String? = nil, y: String? = nil) {
                            self.x = x
                            self.y = y
                        }
                    }
                }

                extension Shop.Item {
                    @Coded(keys: .snake, nulls: .omitted)
                    public struct B: Hashable, Sendable, JSON.Coded {
                        public var x: String?
                        public var y: String?

                        public init(x: String? = nil, y: String? = nil) {
                            self.x = x
                            self.y = y
                        }
                    }
                }

                extension Shop.Item {
                    @Coded(keys: .snake, nulls: .omitted)
                    public struct C: Hashable, Sendable, JSON.Coded {
                        public var x: String?
                        public var y: String?

                        public init(x: String? = nil, y: String? = nil) {
                            self.x = x
                            self.y = y
                        }
                    }
                }

                """#
        )
    }

    @Test
    func `a choice of which one is no object adds the properties of the others`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "required": ["id"],
                 "properties": {"id": {"type": "string"}},
                 "oneOf": [{"type": "object", "properties": {"kind": {"type": "string", "enum": ["a"]}, "a": {"type": "string"}}}, {"type": "string"}]}}
            """#
        )

        #expect(text.contains("public init(id: String, kind: String? = nil, a: String? = nil)"))
    }

    @Test
    func `variants that detail nothing their base leaves free are one type`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "required": ["id"],
                 "properties": {"id": {"type": "string"}},
                 "oneOf": [{"type": "object", "required": ["kind"], "properties": {"kind": {"type": "string", "enum": ["a"]}, "a": {"type": "string"}}},
                     {"type": "object", "required": ["kind"], "properties": {"kind": {"type": "string", "enum": ["b"]}, "b": {"type": "string"}}}]}}
            """#
        )

        #expect(text.contains("public init(id: String, kind: Shop.Item.Kind, a: String? = nil, b: String? = nil)"))
    }

    @Test
    func `variants that detail what their base leaves free have its properties and what either requires`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "required": ["id"],
                 "properties": {"id": {"type": "string"}, "data": {"type": "object"}},
                 "oneOf": [{"type": "object",
                         "required": ["kind", "id"],
                         "properties": {"id": {"type": "string"},
                             "kind": {"type": "string", "enum": ["a"]},
                             "data": {"type": "object", "properties": {"a": {"type": "string"}}}}},
                     {"type": "object",
                         "required": ["kind"],
                         "properties": {"kind": {"type": "string", "enum": ["b"]}, "data": {"type": "object", "properties": {"b": {"type": "string"}}}}}]}}
            """#
        )

        #expect(
            text
                == #"""
                public import JSON
                public import JSON_Macros

                extension Shop {
                    public enum Item: Hashable, Sendable, JSON.Coded {
                        indirect case a(Shop.Item.A)
                        indirect case b(Shop.Item.B)
                        case other(JSON)
                    }
                }

                extension Shop.Item.A.Kind {
                    public var description: String { rawValue }
                }

                extension Shop.Item.A {
                    @Coded(keys: .snake, nulls: .omitted)
                    public struct Data: Hashable, Sendable, JSON.Coded {
                        public var a: String?

                        public init(a: String? = nil) {
                            self.a = a
                        }
                    }
                }

                extension Shop.Item.A {
                    public enum Kind: String, Hashable, Sendable, JSON.Coded, CustomStringConvertible {
                        case a
                    }
                }

                extension Shop.Item.B.Kind {
                    public var description: String { rawValue }
                }

                extension Shop.Item.B {
                    @Coded(keys: .snake, nulls: .omitted)
                    public struct Data: Hashable, Sendable, JSON.Coded {
                        public var b: String?

                        public init(b: String? = nil) {
                            self.b = b
                        }
                    }
                }

                extension Shop.Item.B {
                    public enum Kind: String, Hashable, Sendable, JSON.Coded, CustomStringConvertible {
                        case b
                    }
                }

                extension Shop.Item {
                    public static var coder: Shop.Alternatives<Self> {
                        .init(
                            read: { (json: JSON) throws(JSON.Error) in
                                if json.isObject && json["kind"] == .string("a") { return .a(try Shop.Item.A.coder.parse(json: json)) }
                                if json.isObject && json["kind"] == .string("b") { return .b(try Shop.Item.B.coder.parse(json: json)) }
                                return .other(json)
                            },
                            write: { (value: Self) throws(JSON.Error) in
                                switch value {
                                case .a(let value): try Shop.Item.A.coder.json(value)
                                case .b(let value): try Shop.Item.B.coder.json(value)
                                case .other(let value): value
                                }
                            }
                        )
                    }
                }

                extension Shop.Item {
                    @Coded(keys: .snake, nulls: .omitted)
                    public struct A: Hashable, Sendable, JSON.Coded {
                        public var id: String
                        public let kind: Shop.Item.A.Kind
                        public var data: Shop.Item.A.Data?

                        public init(id: String, data: Shop.Item.A.Data? = nil) {
                            self.id = id
                            self.data = data
                            self.kind = .a
                        }

                        private init(id: String, kind: Shop.Item.A.Kind, data: Shop.Item.A.Data?) {
                            self.id = id
                            self.kind = kind
                            self.data = data
                        }
                    }
                }

                extension Shop.Item {
                    @Coded(keys: .snake, nulls: .omitted)
                    public struct B: Hashable, Sendable, JSON.Coded {
                        public var id: String
                        public let kind: Shop.Item.B.Kind
                        public var data: Shop.Item.B.Data?

                        public init(id: String, data: Shop.Item.B.Data? = nil) {
                            self.id = id
                            self.data = data
                            self.kind = .b
                        }

                        private init(id: String, kind: Shop.Item.B.Kind, data: Shop.Item.B.Data?) {
                            self.id = id
                            self.kind = kind
                            self.data = data
                        }
                    }
                }

                """#
        )
    }

    @Test
    func `variants with one fixed value are one type`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "required": ["id"],
                 "properties": {"id": {"type": "string"}, "data": {"type": "object"}},
                 "oneOf": [{"type": "object",
                         "required": ["kind"],
                         "properties": {"kind": {"type": "string", "enum": ["a"]}, "data": {"type": "object", "properties": {"a": {"type": "string"}}}}},
                     {"type": "object",
                         "required": ["kind"],
                         "properties": {"kind": {"type": "string", "enum": ["a"]}, "data": {"type": "object", "properties": {"b": {"type": "string"}}}}}]}}
            """#
        )

        #expect(text.contains("public struct Item: "))
        #expect(text.contains("public var data: JSON?"))
    }

    @Test
    func `variants whose free object no variant details are one type`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "required": ["id"],
                 "properties": {"id": {"type": "string"}, "data": {"type": "object"}},
                 "oneOf": [{"type": "object", "required": ["kind"], "properties": {"kind": {"type": "string", "enum": ["a"]}, "data": {"type": "object"}}},
                     {"type": "object",
                         "required": ["kind"],
                         "properties": {"kind": {"type": "string", "enum": ["b"]}, "x": {"type": "object", "properties": {"b": {"type": "string"}}}}}]}}
            """#
        )

        #expect(text.contains("public struct Item: "))
        #expect(text.contains("public var data: JSON?"))
        #expect(text.contains("public var x: Shop.Item.X?"))
    }

    @Test
    func `a choice of objects in a multipart body is sent as JSON, and one with a text is a field`() throws {
        let text = try Shop.request(
            #"""
            {"type": "object",
             "required": ["file", "meta"],
             "properties": {"file": {"type": "string", "format": "binary"},
                 "meta": {"anyOf": [{"type": "object", "properties": {"a": {"type": "string"}}}, {"type": "object", "properties": {"b": {"type": "string"}}}]},
                 "maybe": {"anyOf": [{"type": "object", "properties": {"a": {"type": "string"}}}, {"type": "null"}]},
                 "text": {"anyOf": [{"type": "string"}, {"type": "object", "properties": {"a": {"type": "string"}}}]},
                 "none": {"anyOf": [{"type": "null"}, {"type": "null"}]},
                 "plain": {"type": "string"}}}
            """#,
            as: "multipart/form-data"
        )

        #expect(text.contains(#"public static var contentTypes: [String: String] { ["meta": "application/json", "maybe": "application/json"] }"#))
        #expect(text.contains("public var text: Shop.API.Item.Request.Create.Values.Text?\n        public var none: [String: String]?\n        public var plain: String?\n"))
    }

    @Test
    func `the empty text in a form clears a value, a named one too`() throws {
        let text = try Shop.request(
            ##"""
            {"type": "object",
             "properties": {"at": {"anyOf": [{"type": "string", "format": "date-time"}, {"type": "string", "enum": [""]}]},
                 "text": {"anyOf": [{"type": "string"}, {"type": "string", "enum": [""]}]},
                 "ref": {"$ref": "#/components/schemas/Named"},
                 "words": {"$ref": "#/components/schemas/Words"},
                 "mode": {"type": "string", "enum": ["a", "b", ""]}}}
            """##,
            schemas: #"""
                {"Named": {"anyOf": [{"type": "object", "properties": {"a": {"type": "string"}}}, {"type": "integer"}, {"type": "string", "enum": [""]}]},
                 "Words": {"anyOf": [{"type": "string"}, {"type": "string", "maxLength": 3}]}}
                """#
        )

        #expect(
            text.contains(
                "public var at: Shop.Change<Coder::Coder.Text<IETF.RFC.`3339`.DateTime>>?\n        public var text: Shop.Change<String>?\n        public var ref: Shop.Change<Shop.NamedForm>?\n        public var words: String?\n        public var mode: Shop.Change<Shop.API.Item.Request.Create.Mode>?\n"
            )
        )
    }

    @Test
    func `a file or null is a file, and a file or a number is a field`() throws {
        let text = try Shop.request(
            #"""
            {"type": "object",
             "properties": {"file": {"anyOf": [{"type": "string", "format": "binary"}, {"type": "null"}]},
                 "two": {"anyOf": [{"type": "string", "format": "binary"}, {"type": "integer"}]},
                 "list": {"anyOf": [{"type": "array", "items": {"type": "string", "format": "binary"}}, {"type": "null"}]}}}
            """#,
            as: "multipart/form-data"
        )

        #expect(text.contains("public var file: HTTP.Body.Multipart.File?"))
        #expect(text.contains("public var list: [HTTP.Body.Multipart.File]"))
        #expect(text.contains("public var two: Shop.API.Item.Request.Create.Values.Two?"))
    }

    @Test
    func `each shape of a property gives its type`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "properties": {"at": {"anyOf": [{"type": "string", "format": "date-time"}, {"type": "string", "enum": [""]}]},
                     "only": {"anyOf": [{"type": "string"}, {"required": ["b"]}, {"not": {"required": ["c"]}}]},
                     "any": {"anyOf": [{"type": "string"}, true]},
                     "twice": {"anyOf": [{"type": "integer"}, {"type": "integer"}]},
                     "null": {"type": "null"},
                     "list": {"type": "array", "items": {"type": ["string", "null"]}},
                     "open": {"type": "array", "items": {"type": ["object", "null"]}},
                     "map": {"type": "object", "additionalProperties": {"type": "object", "properties": {"a": {"type": "string"}}}},
                     "free": {"type": "object", "additionalProperties": {}},
                     "num": {"type": "number", "format": "decimal"},
                     "u": {"type": "integer", "format": "uint64"},
                     "tag": {"oneOf": [{"type": "object", "required": ["a"], "properties": {"a": {"type": "string"}}, "additionalProperties": false}]}}}}
            """#
        )

        #expect(
            text.contains(
                "        public var at: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>?\n        public var only: String?\n        public var any: String?\n        public var twice: Int64?\n        public var null: JSON?\n        public var list: [String?]?\n        public var open: [JSON]?\n        public var map: [String: Shop.Item.Map]?\n        public var free: JSON?\n        public var num: JSON.Decimal?\n        public var u: UInt64?\n        public var tag: Shop.Item.Tag?\n"
            )
        )
        #expect(text.contains(#"if Shop.has(json, ["a"]) { return .a(try String.coder.parse(json: json["a"])) }"#))
    }

    @Test
    func `a property is sensitive where any schema it holds is`() throws {
        let text = try Shop.item(
            ##"""
            {"Secret": {"type": "string", "x-sensitive": true},
             "Item": {"type": "object",
                 "required": ["key", "name", "must"],
                 "properties": {"key": {"type": "string", "x-sensitive": true},
                     "name": {"type": "string"},
                     "must": {"$ref": "#/components/schemas/Secret"},
                     "list": {"type": "array", "items": {"$ref": "#/components/schemas/Secret"}},
                     "map": {"type": "object", "additionalProperties": {"$ref": "#/components/schemas/Secret"}},
                     "pick": {"anyOf": [{"$ref": "#/components/schemas/Secret"}, {"type": "integer"}]},
                     "part": {"allOf": [{"$ref": "#/components/schemas/Secret"}, {"description": "x"}]},
                     "open": {"type": "string", "x-sensitive": false}}}}
            """##
        )

        #expect(
            text.contains(
                "                \"key\": \"hidden\",\n                \"name\": name as Any,\n                \"must\": \"hidden\",\n                \"list\": list.map { _ in \"hidden\" } as Any,\n                \"map\": map.map { _ in \"hidden\" } as Any,\n                \"pick\": pick.map { _ in \"hidden\" } as Any,\n                \"part\": part.map { _ in \"hidden\" } as Any,\n                \"open\": open as Any,\n"
            )
        )
    }

    @Test
    func `every property of a sensitive object is sensitive`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object", "properties": {"a": {"type": "string"}}, "x-sensitive": true}}
            """#
        )

        #expect(text.contains("\"a\": a.map { _ in \"hidden\" } as Any\n"))
    }

    @Test
    func `only a text that is not empty and a truth are fixed`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "required": ["a", "n", "d", "b", "z"],
                 "properties": {"a": {"type": "string", "enum": [""]},
                     "n": {"type": "integer", "enum": [5]},
                     "d": {"type": "string", "enum": ["2020-01-01"], "format": "date"},
                     "b": {"type": "boolean", "enum": [false]},
                     "z": {"type": ["string", "null"], "enum": ["q"]},
                     "o": {"type": "string", "enum": ["m"], "default": "n"}}}}
            """#
        )

        #expect(text.contains("public init(a: String, n: Int64, d: Coder::Coder.Text<IETF.RFC.`3339`.FullDate>, z: String? = nil, o: String? = nil) {"))
        #expect(text.contains("public let b: Shop.Item.B"))
    }

    @Test
    func `members that each allow one required key are told apart by that key`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"oneOf": [{"type": "object", "required": ["a"], "properties": {"a": {"type": "string"}}, "additionalProperties": false},
                     {"type": "object", "required": ["b"], "properties": {"b": {"type": "integer"}}, "additionalProperties": false}]}}
            """#
        )

        #expect(
            text
                == #"""
                public import JSON

                extension Shop {
                    public enum Item: Hashable, Sendable, JSON.Coded {
                        indirect case a(String)
                        indirect case b(Int64)
                        case other(JSON)
                    }
                }

                extension Shop.Item {
                    public static var coder: Shop.Alternatives<Self> {
                        .init(
                            read: { (json: JSON) throws(JSON.Error) in
                                if Shop.has(json, ["a"]) { return .a(try String.coder.parse(json: json["a"])) }
                                if Shop.has(json, ["b"]) { return .b(try Int64.coder.parse(json: json["b"])) }
                                return .other(json)
                            },
                            write: { (value: Self) throws(JSON.Error) in
                                switch value {
                                case .a(let value): .object([("a", try String.coder.json(value))])
                                case .b(let value): .object([("b", try Int64.coder.json(value))])
                                case .other(let value): value
                                }
                            }
                        )
                    }
                }

                """#
        )
    }

    @Test
    func `one member that allows one key is told by that key`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"oneOf": [{"type": "object", "required": ["a"], "properties": {"a": {"type": "string"}}, "additionalProperties": false}]}}
            """#
        )

        #expect(text.contains("indirect case a(String)\n        case other(JSON)"))
    }

    @Test
    func `two members with one key are told apart by their types`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"oneOf": [{"type": "object", "required": ["a"], "properties": {"a": {"type": "string"}}, "additionalProperties": false},
                     {"type": "object", "required": ["a"], "properties": {"a": {"type": "integer"}}, "additionalProperties": false}]}}
            """#
        )

        #expect(text.contains("indirect case object(Shop.Item.Object)\n        indirect case object2(Shop.Item.Object2)"))
    }

    @Test
    func `a member whose key may be left out is not told by it`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"oneOf": [{"type": "object", "required": ["a"], "properties": {"a": {"type": "string"}}, "additionalProperties": false},
                     {"type": "object", "properties": {"b": {"type": "integer"}}, "additionalProperties": false}]}}
            """#
        )

        #expect(text.contains("indirect case b(Shop.Item.B)"))
    }

    @Test
    func `a member that allows other keys is not told by its key`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"oneOf": [{"type": "object", "required": ["a"], "properties": {"a": {"type": "string"}}},
                     {"type": "object", "required": ["b"], "properties": {"b": {"type": "integer"}}, "additionalProperties": false}]}}
            """#
        )

        #expect(text.contains("indirect case a(Shop.Item.A)"))
    }

    @Test
    func `a member with two keys is not told by one`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"oneOf": [{"type": "object",
                         "required": ["a"],
                         "properties": {"a": {"type": "string"}, "c": {"type": "string"}},
                         "additionalProperties": false},
                     {"type": "object", "required": ["b"], "properties": {"b": {"type": "integer"}}, "additionalProperties": false}]}}
            """#
        )

        #expect(text.contains("indirect case a(Shop.Item.A)"))
    }
}

extension `OpenAPI.Generator.Schemas Tests` {

    private static let flags = #"{"anyOf": [{"type": "boolean"}, {"type": "null"}]}"#

    private static func event(_ word: String) -> String {
        #"{"type": "object", "required": ["event", "data"], "properties": {"event": {"type": "string", "enum": ["\#(word)"]}, "data": {"type": "string"}}}"#
    }

    private static func chat(mark: String = flags, part: String = #"{"type": "object", "properties": {"p": {"type": "string"}}}"#, schemas: String = "{}") throws -> String {
        let body = #"{"type": "object", "properties": {"q": {"type": "string"}, "stream": \#(mark)}}"#
        let whole = #"{"type": "object", "properties": {"t": {"type": "string"}}}"#
        let content = #"{"text/event-stream": {"schema": \#(part)}, "application/json": {"schema": \#(whole)}}"#
        let paths = #"{"/chat": {"post": {"requestBody": {"content": {"application/json": {"schema": \#(body)}}}, "responses": {"200": {"description": "", "content": \#(content)}}}}}"#
        return try #require(try Shop.output(paths: paths, schemas: schemas).contracts["API.Chat"])
    }

    @Test
    func `a reference that leads back to itself is refused`() {
        let schemas = ##"{"A": {"$ref": "#/components/schemas/B"}, "B": {"$ref": "#/components/schemas/A"}}"##
        #expect(throws: OpenAPI.Generator.Error.description(.unresolved(IETF.RFC.`3986`.URI(unchecked: "#/components/schemas/A")))) {
            try Shop.output(paths: #"{"/a": {"get": \#(Shop.operation(reply: ##"{"$ref": "#/components/schemas/A"}"##))}}"#, schemas: schemas)
        }
    }

    @Test
    func `a property that is true or null switches a stream, and one that is a text too stays a field`() throws {
        let flag = try Self.chat()
        #expect(flag.contains(#"HTTP.Body.json(Shop.API.Chat.Request.Create.self, marking: "stream", as: true)"#))
        #expect(!flag.contains("public var stream"))
        for mark in [#"{"anyOf": [{"type": "boolean"}, {"type": "string"}]}"#, #"{"type": "null"}"#] {
            let text = try Self.chat(mark: mark)
            #expect(!text.contains("marking"))
            #expect(text.contains("public var stream: "))
        }
    }

    @Test(arguments: [
        ("a, b", ".named"), ("a", ".named"), ("a, open", ".events"),
    ])
    func `a stream takes the names of its events only where every part has a name and data`(parts: String, kind: String) throws {
        let open = #"{"type": "object", "required": ["event"], "properties": {"event": {"type": "string"}}}"#
        let members = parts.split(separator: ", ").map { $0 == "open" ? open : Self.event(String($0)) }
        let text = try Self.chat(part: members.count == 1 ? members[0] : #"{"anyOf": [\#(members.joined(separator: ", "))]}"#)
        #expect(text.contains("public static var stream: HTTP.Reply.Stream { .init(\(kind)) }"))
    }

    private static let texts = #"{"type": "array", "items": {"type": "string"}}"#

    private static func call(_ properties: String, schemas: String = "{}") throws -> OpenAPI.Generator.Output {
        try Shop.output(paths: #"{"/a": {"get": \#(Shop.operation(reply: #"{"type": "object", "properties": {\#(properties)}}"#))}}"#, schemas: schemas)
    }

    @Test(arguments: [
        (#""object": {"type": "string", "enum": ["list"]}"#, "a.list()"),
        (#""object": {"type": "string", "enum": ["item"]}, "x": \#(texts)"#, "a.get()"),
        (##""object": {"$ref": "#/components/schemas/Word"}"##, "a.list()"),
        (#""total_count": {"type": "integer"}, "x": \#(texts)"#, "a.list()"),
        (#""total_count": {"type": "integer"}, "x": {"type": "string"}"#, "a.get()"),
        (#""x": \#(texts)"#, "a.get()"),
    ])
    func `a reply is a list where it says so, or counts what its list holds`(properties: String, name: String) throws {
        let output = try Self.call(properties, schemas: #"{"Word": {"type": "string", "const": "list"}}"#)
        #expect(output.record.operations["GET /a"] == name)
    }

    @Test(arguments: [
        (#""x": \#(texts), "next_page": {"type": "string"}"#, true),
        (#""x": \#(texts), "has-more": {"type": "boolean"}"#, true),
        (#""x": \#(texts), "y": \#(texts), "next_page": {"type": "string"}"#, false),
        (#""x": \#(texts), "name": {"type": "string"}"#, false),
        (#""next": {"type": "string"}"#, false),
        (#""x": \#(texts), "next": \#(texts)"#, false),
    ])
    func `a reply is doubtful where it holds one list and a word for the next page`(properties: String, isDoubtful: Bool) throws {
        #expect(try Self.call(properties).doubtful == (isDoubtful ? ["GET /a"] : []))
    }

    private static func routed(_ schema: String, components: String) throws -> OpenAPI.Generator.Output {
        let paths = #"{"/item/{key}": {"get": {"parameters": [{"name": "key", "in": "path", "required": true, "schema": \#(schema)}], "responses": {}}}}"#
        let text = #"{"openapi": "3.1.0", "info": {"title": "Shop", "version": "1"}, "paths": \#(paths)\#(components)}"#
        let document = try OpenAPI.Document(try `OpenAPI.Generator.Profile Tests`.value(text))
        return try OpenAPI.Generator(document, profile: .init(namespace: "Shop")).output()
    }

    @Test(arguments: ["", #", "components": {}"#, #", "components": {"schemas": {}}"#])
    func `a choice of values in a path is a type, also where the description names no schema`(components: String) throws {
        let choice = #"{"anyOf": [{"type": "integer"}, {"type": "string", "format": "uuid"}]}"#
        let output = try Self.routed(choice, components: components)
        #expect(output.record.types == ["{key} (Form)": "KeyForm"])
        #expect(output.types["Types.KeyForm"]?.contains("        case integer(Int64)\n        case text(Coder::Coder.Text<IETF.RFC.`9562`.UUID>)\n        case other(String)\n") == true)
    }

    @Test(arguments: [
        #"{"anyOf": [{"type": "integer"}, {"type": "array", "items": {"type": "string"}}]}"#,
        #"{"anyOf": [{"type": "string"}, {"type": "string", "maxLength": 2}]}"#,
        #"{"anyOf": [{"type": "integer"}, {"type": "null"}]}"#,
    ])
    func `a choice in a path that holds more than values, only texts or one value, stays text`(choice: String) throws {
        let output = try Self.routed(choice, components: "")
        #expect(output.record.types.isEmpty)
        #expect(output.record.operations["GET /item/{key}"] == "item.get(key:)")
        #expect(output.contracts["API.Item"]?.contains("func get(key: String)") == true)
    }

    @Test
    func `a choice in a path that the description names keeps that name`() throws {
        let output = try Self.routed(
            ##"{"$ref": "#/components/schemas/Key"}"##,
            components: #", "components": {"schemas": {"Key": {"anyOf": [{"type": "integer"}, {"type": "boolean"}]}}}"#
        )
        #expect(output.record.types == ["Key (Form)": "KeyForm"])
    }

    @Test
    func `the least length of a list is found in a choice of a list and null, and counted from the route`() throws {
        let list = #"{"type": "array", "items": {"type": "string"}, "minItems": 2}"#
        let parameters = #"[{"name": "ids", "in": "query", "required": true, "schema": {"anyOf": [{"type": "null"}, \#(list)]}}, {"name": "all", "in": "query", "schema": \#(Self.texts)}]"#
        let output = try Shop.output(paths: #"{"/item": {"get": {"parameters": \#(parameters), "responses": {}}}}"#)
        #expect(output.contracts["API.Item"]?.contains(#"HTTP.Query.form(Shop.API.Item.Request.GetQuery.self).minimum(2, "ids") { $0.ids?.count }"# + "\n") == true)
    }

    @Test
    func `parts without a type are an object, also where they have no property`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object", "properties": {"labels": {"allOf": [{"type": "object", "additionalProperties": {"type": "string"}}]}}}}
            """#
        )

        #expect(text.contains("public var labels: [String: String]?\n"))
    }

    static let varying =
        #"{"type": "object", "properties": {"id": {"type": "string"}}, "anyOf": [{"type": "object", "properties": {"kind": {"type": "string", "enum": ["a"], "default": "a"}}}, {"type": "object", "properties": {"b": {"type": "string"}}}]}"#

    @Test(arguments: [varying, #"{"allOf": [\#(varying)]}"#])
    func `a value that only one form of a choice fixes is not fixed for the whole`(item: String) throws {
        let text = try Shop.item(#"{"Item": \#(item)}"#)

        #expect(text.contains("public var kind: String?\n"))
        #expect(!text.contains("public let kind"))
    }
}
