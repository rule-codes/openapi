import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Shape Tests` {

    typealias Shop = `OpenAPI Interface Tests`
}

extension `OpenAPI.Generator.Shape Tests` {

    @Test
    func `a later part that only describes a reference leaves it`() throws {
        let text = try Shop.item(
            ##"""
            {"T": {"type": "object", "properties": {"t": {"type": "string"}}},
             "Item": {"allOf": [{"type": "object", "properties": {"p": {"$ref": "#/components/schemas/T"}, "id": {"type": "string"}}},
                     {"type": "object", "properties": {"p": {"description": "d"}}}]}}
            """##
        )

        #expect(text.contains("public var p: Shop.T?"))
    }

    @Test
    func `a value written alone in an allOf keeps its cases and its format`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object", "properties": {
              "state": {"allOf": [{"type": "string", "enum": ["open", "shut"], "title": "State"}], "description": "d"},
              "made": {"allOf": [{"type": "string", "format": "uuid"}], "description": "d"}}}}
            """#
        )

        #expect(text.contains("public var state: Shop.Item.State?"))
        #expect(text.contains("case shut"))
        #expect(text.contains("public var made: Coder::Coder.Text<IETF.RFC.`9562`.UUID>?"))
    }

    @Test
    func `a later part that only describes a choice leaves it`() throws {
        let text = try Shop.item(
            #"""
            {"T": {"type": "object", "properties": {"t": {"type": "string"}}},
             "Item": {"allOf": [{"type": "object", "properties": {"p": {"anyOf": [{"type": "string"}, {"type": "integer"}]}, "id": {"type": "string"}}},
                     {"type": "object", "properties": {"p": {"description": "d"}}}]}}
            """#
        )

        #expect(text.contains("indirect case text(String)\n        indirect case integer(Int64)"))
    }

    @Test
    func `a later part that is a reference replaces the earlier one`() throws {
        let text = try Shop.item(
            ##"""
            {"T": {"type": "object", "properties": {"t": {"type": "string"}}},
             "Item": {"allOf": [{"type": "object", "properties": {"p": {"type": "string"}, "id": {"type": "string"}}},
                     {"type": "object", "properties": {"p": {"$ref": "#/components/schemas/T"}}}]}}
            """##
        )

        #expect(text.contains("public var p: Shop.T?"))
    }

    @Test
    func `a later part that is a choice replaces the earlier one`() throws {
        let text = try Shop.item(
            #"""
            {"T": {"type": "object", "properties": {"t": {"type": "string"}}},
             "Item": {"allOf": [{"type": "object", "properties": {"p": {"type": "string"}, "id": {"type": "string"}}},
                     {"type": "object", "properties": {"p": {"oneOf": [{"type": "string"}, {"type": "integer"}]}}}]}}
            """#
        )

        #expect(text.contains("indirect case text(String)\n        indirect case integer(Int64)"))
    }

    @Test
    func `an object that two parts describe holds the properties of both`() throws {
        let text = try Shop.item(
            #"""
            {"T": {"type": "object", "properties": {"t": {"type": "string"}}},
             "Item": {"allOf": [{"type": "object", "properties": {"p": {"type": "object", "properties": {"a": {"type": "string"}}}, "id": {"type": "string"}}},
                     {"type": "object", "properties": {"p": {"type": "object", "properties": {"b": {"type": "string"}}}}}]}}
            """#
        )

        #expect(text.contains("public var a: String?\n        public var b: String?"))
    }

    @Test
    func `a later part of a list keeps what the list holds`() throws {
        let text = try Shop.item(
            #"""
            {"T": {"type": "object", "properties": {"t": {"type": "string"}}},
             "Item": {"allOf": [{"type": "object", "properties": {"p": {"type": "array", "items": {"type": "string"}}, "id": {"type": "string"}}},
                     {"type": "object", "properties": {"p": {"type": "array", "minItems": 1}}}]}}
            """#
        )

        #expect(text.contains("public var p: [String]?"))
    }

    @Test
    func `a later part of another type replaces the earlier one`() throws {
        let text = try Shop.item(
            #"""
            {"T": {"type": "object", "properties": {"t": {"type": "string"}}},
             "Item": {"allOf": [{"type": "object", "properties": {"p": {"type": "string"}, "id": {"type": "string"}}},
                     {"type": "object", "properties": {"p": {"type": "integer"}}}]}}
            """#
        )

        #expect(text.contains("public var p: Int64?"))
    }

    @Test
    func `a later part that is an object replaces a text`() throws {
        let text = try Shop.item(
            #"""
            {"T": {"type": "object", "properties": {"t": {"type": "string"}}},
             "Item": {"allOf": [{"type": "object", "properties": {"p": {"type": "string"}, "id": {"type": "string"}}},
                     {"type": "object", "properties": {"p": {"type": "object", "properties": {"b": {"type": "string"}}}}}]}}
            """#
        )

        #expect(text.contains("public init(b: String? = nil)"))
    }

    @Test
    func `a later part that repeats the earlier one adds only what is new`() throws {
        let text = try Shop.item(
            #"""
            {"T": {"type": "object", "properties": {"t": {"type": "string"}}},
             "Item": {"allOf": [{"type": "object", "properties": {"p": {"type": "object", "properties": {"a": {"type": "string"}}}, "id": {"type": "string"}}},
                     {"type": "object",
                         "properties": {"p": {"allOf": [{"type": "object", "properties": {"a": {"type": "string"}}}, {"type": "object", "properties": {"b": {"type": "string"}}}]}}}]}}
            """#
        )

        #expect(text.contains("public init(a: String? = nil, b: String? = nil)"))
    }

    @Test
    func `a later part that states another format replaces it`() throws {
        let text = try Shop.item(
            #"""
            {"T": {"type": "object", "properties": {"t": {"type": "string"}}},
             "Item": {"allOf": [{"type": "object", "properties": {"p": {"type": "string", "format": "date"}, "id": {"type": "string"}}},
                     {"type": "object", "properties": {"p": {"format": "date-time"}}}]}}
            """#
        )

        #expect(text.contains("public var p: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>?"))
    }

    @Test
    func `a later part that says more of the items adds to them`() throws {
        let text = try Shop.item(
            #"""
            {"T": {"type": "object", "properties": {"t": {"type": "string"}}},
             "Item": {"allOf": [{"type": "object",
                         "properties": {"p": {"type": "array", "items": {"type": "object", "properties": {"a": {"type": "string"}}}}, "id": {"type": "string"}}},
                     {"type": "object", "properties": {"p": {"items": {"type": "object", "properties": {"b": {"type": "string"}}}}}}]}}
            """#
        )

        #expect(text.contains("public var p: [Shop.Item.P]?"))
        #expect(text.contains("public init(a: String? = nil, b: String? = nil)"))
    }

    @Test
    func `a part said twice is said once`() throws {
        let text = try Shop.item(
            #"""
            {"T": {"type": "object", "properties": {"t": {"type": "string"}}},
             "Item": {"allOf": [{"type": "object", "properties": {"p": {"type": "string"}, "id": {"type": "string"}}},
                     {"type": "object", "properties": {"p": {"type": "string"}}}]}}
            """#
        )

        #expect(text.contains("public var p: String?"))
    }

    @Test
    func `the kind of a schema is what it states, or what its values and properties are`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "properties": {"u": {"enum": ["a", "b"]},
                     "v": {"enum": [1, 2]},
                     "w": {"enum": ["a", 2]},
                     "p": {"properties": {"a": {"type": "string"}}},
                     "n": {"type": ["null"]},
                     "m": {"type": ["null", "integer"]},
                     "e64": {"type": "string", "contentEncoding": "base64"},
                     "eu": {"type": "string", "contentEncoding": "base64url"},
                     "eg": {"type": "string", "contentEncoding": "gzip", "format": "date"},
                     "any0": {"oneOf": [{"type": "string"}]},
                     "c": {"const": "x"},
                     "i": {"type": "integer", "format": "decimal"},
                     "xx": {"type": ["string"], "enum": ["a", "b"]}}}}
            """#
        )

        #expect(
            text
                == #"""
                public import JSON
                public import JSON_Macros
                public import IETF_RFC_4648
                import JSON_IETF_RFC_4648

                extension Shop {
                    @Coded(keys: .snake, nulls: .omitted)
                    public struct Item: Hashable, Sendable, JSON.Coded {
                        public var u: Shop.Item.U?
                        public var v: JSON?
                        public var w: JSON?
                        public var p: Shop.Item.P?
                        public var n: JSON?
                        public var m: Int64?
                        public var e64: IETF.RFC.`4648`.Base64.Bytes?
                        public var eu: IETF.RFC.`4648`.Base64.URL.Bytes?
                        public var eg: String?
                        public var any0: String?
                        public var c: String?
                        public var i: Int64?
                        public var xx: Shop.Item.Xx?

                        public init(u: Shop.Item.U? = nil, v: JSON? = nil, w: JSON? = nil, p: Shop.Item.P? = nil, n: JSON? = nil, m: Int64? = nil, e64: IETF.RFC.`4648`.Base64.Bytes? = nil, eu: IETF.RFC.`4648`.Base64.URL.Bytes? = nil, eg: String? = nil, any0: String? = nil, c: String? = nil, i: Int64? = nil, xx: Shop.Item.Xx? = nil) {
                            self.u = u
                            self.v = v
                            self.w = w
                            self.p = p
                            self.n = n
                            self.m = m
                            self.e64 = e64
                            self.eu = eu
                            self.eg = eg
                            self.any0 = any0
                            self.c = c
                            self.i = i
                            self.xx = xx
                        }
                    }
                }

                extension Shop.Item.U {
                    public init(rawValue: String) {
                        self =
                            switch rawValue {
                            case "a": .a
                            case "b": .b
                            default: .other(rawValue)
                            }
                    }

                    public var rawValue: String { description }

                    public var description: String {
                        switch self {
                        case .a: "a"
                        case .b: "b"
                        case .other(let value): value
                        }
                    }
                }

                extension Shop.Item.Xx {
                    public init(rawValue: String) {
                        self =
                            switch rawValue {
                            case "a": .a
                            case "b": .b
                            default: .other(rawValue)
                            }
                    }

                    public var rawValue: String { description }

                    public var description: String {
                        switch self {
                        case .a: "a"
                        case .b: "b"
                        case .other(let value): value
                        }
                    }
                }

                extension Shop.Item {
                    public enum U: Hashable, Sendable, JSON.Coded, RawRepresentable, CustomStringConvertible {
                        case a
                        case b
                        case other(String)
                    }
                }

                extension Shop.Item {
                    @Coded(keys: .snake, nulls: .omitted)
                    public struct P: Hashable, Sendable, JSON.Coded {
                        public var a: String?

                        public init(a: String? = nil) {
                            self.a = a
                        }
                    }
                }

                extension Shop.Item {
                    public enum Xx: Hashable, Sendable, JSON.Coded, RawRepresentable, CustomStringConvertible {
                        case a
                        case b
                        case other(String)
                    }
                }

                """#
        )
    }

    @Test
    func `parts add their properties, their nulls, their first rule for other keys and their sensitivity`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"allOf": [{"type": "object", "required": ["a"], "properties": {"a": {"type": "string"}}},
                     {"type": ["object", "null"]},
                     {"type": "object", "additionalProperties": {"type": "integer"}},
                     {"additionalProperties": {"type": "boolean"}},
                     {"x-sensitive": true}]}}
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
                        public var a: String
                        @Rest
                        public var additional: [String: Int64]

                        public init(a: String, additional: [String: Int64] = [:]) {
                            self.a = a
                            self.additional = additional
                        }
                    }
                }

                extension Shop.Item: Swift.CustomReflectable {
                    public var customMirror: Swift.Mirror {
                        Swift.Mirror(
                            self,
                            children: [
                                "a": "hidden",
                                "additional": "hidden",
                            ],
                            displayStyle: .struct
                        )
                    }
                }

                """#
        )
    }

    @Test
    func `the choices of several parts all count`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"allOf": [{"anyOf": [{"type": "object", "required": ["a"], "properties": {"a": {"type": "string"}}},
                             {"type": "object", "required": ["b"], "properties": {"b": {"type": "string"}}}]},
                     {"oneOf": [{"type": "object", "properties": {"c": {"type": "string"}}}, {"type": "object", "properties": {"d": {"type": "string"}}}]},
                     {"anyOf": [{"type": "object", "properties": {"e": {"type": "string"}}}]}]}}
            """#
        )

        #expect(text.contains("public init(a: String? = nil, b: String? = nil, c: String? = nil, d: String? = nil, e: String? = nil)"))
    }

    @Test
    func `a choice in the only part is the choice of the whole`() throws {
        let text = try Shop.item(#"{"Item": {"allOf": [{"anyOf": [{"type": "string"}, {"type": "integer"}]}]}}"#)

        #expect(text.contains("indirect case text(String)\n        indirect case integer(Int64)"))
    }

    @Test
    func `a later part that holds the earlier one and adds null may be null`() throws {
        let text = try Shop.item(
            ##"""
            {"T": {"type": "object", "properties": {"t": {"type": "string"}}},
             "Item": {"allOf": [{"type": "object", "required": ["p"], "properties": {"p": {"$ref": "#/components/schemas/T"}}},
                     {"type": "object", "properties": {"p": {"allOf": [{"$ref": "#/components/schemas/T"}], "nullable": true}}}]}}
            """##
        )

        #expect(text.contains("public var p: Shop.Item.P?\n"))
    }

    @Test
    func `a later part that is a choice replaces the null of the earlier one too`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"allOf": [{"type": "object", "required": ["p"], "properties": {"p": {"type": "string", "nullable": true}}},
                     {"type": "object", "properties": {"p": {"oneOf": [{"type": "string"}, {"type": "integer"}]}}}]}}
            """#
        )

        #expect(text.contains("public var p: Shop.Item.P\n"))
    }
}
