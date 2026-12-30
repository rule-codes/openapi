import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Types Tests` {

    typealias Shop = `OpenAPI Interface Tests`
}

extension `OpenAPI.Generator.Types Tests` {

    @Test
    func `a union reads its most telling member first and tests each by its kind`() throws {
        let text = try Shop.item(
            ##"""
            {"Item": {"anyOf": [{"type": "object",
                         "required": ["a", "n", "m"],
                         "properties": {"a": {"type": "string"}, "n": {"type": ["string", "null"]}, "m": {"type": "string"}}},
                     {"type": "object", "required": ["on", "r"], "properties": {"on": {"type": "boolean", "enum": [true]}, "r": {"type": "string"}}},
                     {"type": "object", "required": ["off"], "properties": {"off": {"type": "boolean", "enum": [false]}}},
                     {"type": "array", "items": {"type": "string"}},
                     {"type": "string"},
                     {"type": "string", "enum": ["x", "y"]},
                     {"type": "boolean"},
                     {"type": "integer"},
                     {"anyOf": [{"type": "boolean"}, {"type": "array", "items": {"type": "string"}}], "title": "Pair"},
                     {"anyOf": [{"type": "boolean"}, {}], "title": "Open"},
                     {"anyOf": [{"type": "integer"}, {"type": "number"}], "title": "Count"},
                     {"anyOf": [{"type": "object", "properties": {"z": {"type": "string"}}}, {"type": "boolean"}], "title": "Deep"},
                     {"anyOf": [{"type": "boolean"}, {"$ref": "#/components/schemas/Free"}], "title": "Wide"}]},
             "Free": {}}
            """##
        )

        #expect(
            text
                == #"""
                public import JSON
                public import JSON_Macros

                extension Shop {
                    public enum Item: Hashable, Sendable, JSON.Coded {
                        indirect case a(Shop.Item.A)
                        indirect case on(Shop.Item.On)
                        indirect case off(Shop.Item.Off)
                        indirect case list([String])
                        indirect case text(String)
                        indirect case choice(Shop.Item.Choice)
                        indirect case flag(Bool)
                        indirect case integer(Int64)
                        indirect case pair(Shop.Item.Pair)
                        indirect case open(Bool)
                        indirect case count(Shop.Item.Count)
                        indirect case deep(Shop.Item.Deep)
                        indirect case wide(Shop.Item.Wide)
                        case other(JSON)
                    }
                }

                extension Shop.Item.On.OnValue {
                    public static var coder: Shop.Alternatives<Self> {
                        .init(
                            read: { (json: JSON) throws(JSON.Error) in
                                guard json == .bool(true) else { throw .typeMismatch(expected: "true", got: "another value") }
                                return .`true`
                            },
                            write: { (_: Self) throws(JSON.Error) in .bool(true) }
                        )
                    }
                }

                extension Shop.Item.On {
                    public enum OnValue: Hashable, Sendable, JSON.Coded {
                        case `true`
                    }
                }

                extension Shop.Item.Off.OffValue {
                    public static var coder: Shop.Alternatives<Self> {
                        .init(
                            read: { (json: JSON) throws(JSON.Error) in
                                guard json == .bool(false) else { throw .typeMismatch(expected: "false", got: "another value") }
                                return .`false`
                            },
                            write: { (_: Self) throws(JSON.Error) in .bool(false) }
                        )
                    }
                }

                extension Shop.Item.Off {
                    public enum OffValue: Hashable, Sendable, JSON.Coded {
                        case `false`
                    }
                }

                extension Shop.Item.Choice {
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

                extension Shop.Item.Pair {
                    public static var coder: Shop.Alternatives<Self> {
                        .init(
                            read: { (json: JSON) throws(JSON.Error) in
                                if json.isBool { return .flag(try Bool.coder.parse(json: json)) }
                                if json.isArray { return .list(try JSON.Array(String.coder).parse(json: json)) }
                                return .other(json)
                            },
                            write: { (value: Self) throws(JSON.Error) in
                                switch value {
                                case .flag(let value): try Bool.coder.json(value)
                                case .list(let value): try JSON.Array(String.coder).json(value)
                                case .other(let value): value
                                }
                            }
                        )
                    }
                }

                extension Shop.Item.Count {
                    public static var coder: Shop.Alternatives<Self> {
                        .init(
                            read: { (json: JSON) throws(JSON.Error) in
                                if json.isNumber {
                                    do throws(JSON.Error) {
                                        return .integer(try Int64.coder.parse(json: json))
                                    } catch {}
                                }
                                if json.isNumber { return .number(try Double.coder.parse(json: json)) }
                                return .other(json)
                            },
                            write: { (value: Self) throws(JSON.Error) in
                                switch value {
                                case .integer(let value): try Int64.coder.json(value)
                                case .number(let value): try Double.coder.json(value)
                                case .other(let value): value
                                }
                            }
                        )
                    }
                }

                extension Shop.Item.Deep {
                    public static var coder: Shop.Alternatives<Self> {
                        .init(
                            read: { (json: JSON) throws(JSON.Error) in
                                if json.isObject { return .object(try Shop.Item.Deep.Object.coder.parse(json: json)) }
                                if json.isBool { return .flag(try Bool.coder.parse(json: json)) }
                                return .other(json)
                            },
                            write: { (value: Self) throws(JSON.Error) in
                                switch value {
                                case .object(let value): try Shop.Item.Deep.Object.coder.json(value)
                                case .flag(let value): try Bool.coder.json(value)
                                case .other(let value): value
                                }
                            }
                        )
                    }
                }

                extension Shop.Item.Deep {
                    @Coded(keys: .snake, nulls: .omitted)
                    public struct Object: Hashable, Sendable, JSON.Coded {
                        public var z: String?

                        public init(z: String? = nil) {
                            self.z = z
                        }
                    }
                }

                extension Shop.Item.Wide {
                    public static var coder: Shop.Alternatives<Self> {
                        .init(
                            read: { (json: JSON) throws(JSON.Error) in
                                if json.isBool { return .flag(try Bool.coder.parse(json: json)) }
                                if true { return .free(try JSON.coder.parse(json: json)) }
                                return .other(json)
                            },
                            write: { (value: Self) throws(JSON.Error) in
                                switch value {
                                case .flag(let value): try Bool.coder.json(value)
                                case .free(let value): try JSON.coder.json(value)
                                case .other(let value): value
                                }
                            }
                        )
                    }
                }

                extension Shop.Item {
                    public static var coder: Shop.Alternatives<Self> {
                        .init(
                            read: { (json: JSON) throws(JSON.Error) in
                                if json.isObject && json["on"] == .bool(true) { return .on(try Shop.Item.On.coder.parse(json: json)) }
                                if json.isObject && json["off"] == .bool(false) { return .off(try Shop.Item.Off.coder.parse(json: json)) }
                                if json.isObject && Shop.has(json, ["a", "m"]) { return .a(try Shop.Item.A.coder.parse(json: json)) }
                                if json.isString && [.string("x"), .string("y")].contains(json) { return .choice(try Shop.Item.Choice.coder.parse(json: json)) }
                                if json.isArray { return .list(try JSON.Array(String.coder).parse(json: json)) }
                                if json.isString { return .text(try String.coder.parse(json: json)) }
                                if json.isBool {
                                    do throws(JSON.Error) {
                                        return .flag(try Bool.coder.parse(json: json))
                                    } catch {}
                                }
                                if json.isNumber {
                                    do throws(JSON.Error) {
                                        return .integer(try Int64.coder.parse(json: json))
                                    } catch {}
                                }
                                if json.isBool || json.isArray { return .pair(try Shop.Item.Pair.coder.parse(json: json)) }
                                if json.isBool { return .open(try Bool.coder.parse(json: json)) }
                                if json.isNumber { return .count(try Shop.Item.Count.coder.parse(json: json)) }
                                if json.isObject || json.isBool { return .deep(try Shop.Item.Deep.coder.parse(json: json)) }
                                if true { return .wide(try Shop.Item.Wide.coder.parse(json: json)) }
                                return .other(json)
                            },
                            write: { (value: Self) throws(JSON.Error) in
                                switch value {
                                case .a(let value): try Shop.Item.A.coder.json(value)
                                case .on(let value): try Shop.Item.On.coder.json(value)
                                case .off(let value): try Shop.Item.Off.coder.json(value)
                                case .list(let value): try JSON.Array(String.coder).json(value)
                                case .text(let value): try String.coder.json(value)
                                case .choice(let value): try Shop.Item.Choice.coder.json(value)
                                case .flag(let value): try Bool.coder.json(value)
                                case .integer(let value): try Int64.coder.json(value)
                                case .pair(let value): try Shop.Item.Pair.coder.json(value)
                                case .open(let value): try Bool.coder.json(value)
                                case .count(let value): try Shop.Item.Count.coder.json(value)
                                case .deep(let value): try Shop.Item.Deep.coder.json(value)
                                case .wide(let value): try Shop.Item.Wide.coder.json(value)
                                case .other(let value): value
                                }
                            }
                        )
                    }
                }

                extension Shop.Item {
                    @Coded(keys: .snake)
                    public struct A: Hashable, Sendable, JSON.Coded {
                        public var a: String
                        public var m: String
                        public var n: String?

                        public init(a: String, m: String, n: String? = nil) {
                            self.a = a
                            self.m = m
                            self.n = n
                        }
                    }
                }

                extension Shop.Item {
                    @Coded(keys: .snake, nulls: .omitted)
                    public struct On: Hashable, Sendable, JSON.Coded {
                        public let on: Shop.Item.On.OnValue
                        public var r: String

                        public init(r: String) {
                            self.r = r
                            self.on = .`true`
                        }

                        private init(on: Shop.Item.On.OnValue, r: String) {
                            self.on = on
                            self.r = r
                        }
                    }
                }

                extension Shop.Item {
                    @Coded(keys: .snake, nulls: .omitted)
                    public struct Off: Hashable, Sendable, JSON.Coded {
                        public let off: Shop.Item.Off.OffValue

                        public init() {
                            self.off = .`false`
                        }

                        private init(off: Shop.Item.Off.OffValue) {
                            self.off = off
                        }
                    }
                }

                extension Shop.Item {
                    public enum Choice: Hashable, Sendable, JSON.Coded, RawRepresentable, CustomStringConvertible {
                        case x
                        case y
                        case other(String)
                    }
                }

                extension Shop.Item {
                    public enum Pair: Hashable, Sendable, JSON.Coded {
                        indirect case flag(Bool)
                        indirect case list([String])
                        case other(JSON)
                    }
                }

                extension Shop.Item {
                    public enum Count: Hashable, Sendable, JSON.Coded {
                        indirect case integer(Int64)
                        indirect case number(Double)
                        case other(JSON)
                    }
                }

                extension Shop.Item {
                    public enum Deep: Hashable, Sendable, JSON.Coded {
                        indirect case object(Shop.Item.Deep.Object)
                        indirect case flag(Bool)
                        case other(JSON)
                    }
                }

                extension Shop.Item {
                    public enum Wide: Hashable, Sendable, JSON.Coded {
                        indirect case flag(Bool)
                        indirect case free(JSON)
                        case other(JSON)
                    }
                }

                """#
        )
    }

    @Test
    func `a choice in a form reads numbers before dates and free text last`() throws {
        let text = try Shop.request(
            #"""
            {"type": "object",
             "properties": {"exp": {"anyOf": [{"type": "string"}, {"type": "object", "properties": {"o": {"type": "string"}}}],
                     "x-expansionResources": {"oneOf": []}},
                 "words": {"anyOf": [{"type": "string"}, {"type": "string", "maxLength": 3}]},
                 "nums": {"anyOf": [{"type": "string"},
                         {"type": "number"},
                         {"type": "integer"},
                         {"type": "string", "format": "date"},
                         {"type": "string", "enum": ["p", "q"]}]},
                 "free": {"anyOf": [{"type": "string"},
                         {"type": "string", "format": "date"},
                         {"type": "object", "properties": {"a": {"type": "string"}}},
                         {"type": "string", "enum": ["p", "q"]}]},
                 "arr": {"anyOf": [{"type": "array", "items": {"type": "string"}}, {"type": "string", "enum": [""]}]}}}
            """#
        )

        #expect(
            text
                == #"""
                public import Coder
                public import Form
                public import Form_Macros
                public import HTTP
                import HTTP_Router_Form
                public import HTTP_Router_Interface
                import IETF_RFC_9110
                public import Interface
                import Form_IETF_RFC_3339
                public import IETF_RFC_3339

                extension Shop.API {
                    @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
                    public struct Item: Item.Interface, Sendable {
                        public protocol Interface {
                            func create(_ request: Shop.API.Item.Request.Create) async throws(Shop.Failure)
                        }
                    }
                }

                extension Shop.API.Item: HTTP.Interface {}

                extension Shop.API.Item.Create: HTTP.Acknowledged {
                    @HTTP.Route<Input>.Builder
                    public static var route: HTTP.Route<Input> {
                        .post
                        "item"
                        HTTP.Body.form(Shop.API.Item.Request.Create.self)
                    }
                }

                extension Shop.API.Item {
                    public enum Request {}
                }

                extension Shop.API.Item.Request {
                    @Form(keys: .snake, arrays: .repeated)
                    public struct Create: Hashable, Sendable, Form.Coded {
                        public var exp: Shop.Expandable<Shop.API.Item.Request.Create.Exp>?
                        public var words: String?
                        public var nums: Shop.API.Item.Request.Create.Nums?
                        public var free: Shop.API.Item.Request.Create.Free?
                        public var arr: Shop.Change<[String]>?

                        public init(exp: Shop.Expandable<Shop.API.Item.Request.Create.Exp>? = nil, words: String? = nil, nums: Shop.API.Item.Request.Create.Nums? = nil, free: Shop.API.Item.Request.Create.Free? = nil, arr: Shop.Change<[String]>? = nil) {
                            self.exp = exp
                            self.words = words
                            self.nums = nums
                            self.free = free
                            self.arr = arr
                        }
                    }
                }

                extension Shop.API.Item.Request.Create.Nums.Choice {
                    public var description: String { rawValue }
                }

                extension Shop.API.Item.Request.Create.Nums {
                    public static var fields: Shop.Choices<Self> {
                        .init(
                            read: { (node: Form.Node) throws(Form.Error) in
                                if let value = Shop.read(Int64.fields, node) { return .integer(value) }
                                if let value = Shop.read(Shop.API.Item.Request.Create.Nums.Choice.fields, node) { return .choice(value) }
                                if let value = Shop.read(Double.fields, node) { return .number(value) }
                                if let value = Shop.read(Coder::Coder.Text<IETF.RFC.`3339`.FullDate>.fields, node) { return .date(value) }
                                if let value = Shop.read(String.fields, node) { return .text(value) }
                                if case .value(let text) = node { return .other(text) }
                                throw .shape(path: [], expected: "one of 5 forms")
                            },
                            write: { (value: Self, node: inout Form.Node) throws(Form.Error) in
                                switch value {
                                case .integer(let value): try Int64.fields.serialize(value, into: &node)
                                case .choice(let value): try Shop.API.Item.Request.Create.Nums.Choice.fields.serialize(value, into: &node)
                                case .number(let value): try Double.fields.serialize(value, into: &node)
                                case .date(let value): try Coder::Coder.Text<IETF.RFC.`3339`.FullDate>.fields.serialize(value, into: &node)
                                case .text(let value): try String.fields.serialize(value, into: &node)
                                case .other(let value): node = .value(value)
                                }
                            }
                        )
                    }
                }

                extension Shop.API.Item.Request.Create.Nums {
                    public enum Choice: String, Hashable, Sendable, Form.Coded, CustomStringConvertible {
                        case p
                        case q
                    }
                }

                extension Shop.API.Item.Request.Create.Free.Choice {
                    public var description: String { rawValue }
                }

                extension Shop.API.Item.Request.Create.Free {
                    public static var fields: Shop.Choices<Self> {
                        .init(
                            read: { (node: Form.Node) throws(Form.Error) in
                                if let value = Shop.read(Coder::Coder.Text<IETF.RFC.`3339`.FullDate>.fields, node) { return .date(value) }
                                if let value = Shop.read(Shop.API.Item.Request.Create.Free.Object.fields, node) { return .object(value) }
                                if let value = Shop.read(Shop.API.Item.Request.Create.Free.Choice.fields, node) { return .choice(value) }
                                if let value = Shop.read(String.fields, node) { return .text(value) }
                                throw .shape(path: [], expected: "one of 4 forms")
                            },
                            write: { (value: Self, node: inout Form.Node) throws(Form.Error) in
                                switch value {
                                case .date(let value): try Coder::Coder.Text<IETF.RFC.`3339`.FullDate>.fields.serialize(value, into: &node)
                                case .object(let value): try Shop.API.Item.Request.Create.Free.Object.fields.serialize(value, into: &node)
                                case .choice(let value): try Shop.API.Item.Request.Create.Free.Choice.fields.serialize(value, into: &node)
                                case .text(let value): try String.fields.serialize(value, into: &node)
                                }
                            }
                        )
                    }
                }

                extension Shop.API.Item.Request.Create.Free {
                    @Form(keys: .snake, arrays: .repeated)
                    public struct Object: Hashable, Sendable, Form.Coded {
                        public var a: String?

                        public init(a: String? = nil) {
                            self.a = a
                        }
                    }
                }

                extension Shop.API.Item.Request.Create.Free {
                    public enum Choice: String, Hashable, Sendable, Form.Coded, CustomStringConvertible {
                        case p
                        case q
                    }
                }

                extension Shop.API.Item.Request.Create {
                    @Form(keys: .snake, arrays: .repeated)
                    public struct Exp: Hashable, Sendable, Form.Coded {
                        public var o: String?

                        public init(o: String? = nil) {
                            self.o = o
                        }
                    }
                }

                extension Shop.API.Item.Request.Create {
                    public indirect enum Nums: Hashable, Sendable, Form.Coded {
                        case text(String)
                        case number(Double)
                        case integer(Int64)
                        case date(Coder::Coder.Text<IETF.RFC.`3339`.FullDate>)
                        case choice(Shop.API.Item.Request.Create.Nums.Choice)
                        case other(String)
                    }
                }

                extension Shop.API.Item.Request.Create {
                    public indirect enum Free: Hashable, Sendable, Form.Coded {
                        case text(String)
                        case date(Coder::Coder.Text<IETF.RFC.`3339`.FullDate>)
                        case object(Shop.API.Item.Request.Create.Free.Object)
                        case choice(Shop.API.Item.Request.Create.Free.Choice)
                    }
                }

                """#
        )
    }

    @Test
    func `members of one object are told by what they fix, then by how much they require`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"anyOf": [{"type": "object", "required": ["a"], "properties": {"a": {"type": "string"}}},
                     {"type": "object", "required": ["k"], "properties": {"k": {"type": "string", "enum": ["v"]}, "e": {"type": "string"}}},
                     {"type": "object", "required": ["a", "b"], "properties": {"a": {"type": "integer"}, "b": {"type": "string"}}}]}}
            """#
        )

        #expect(
            text.contains(
                "                if json.isObject && json[\"k\"] == .string(\"v\") { return .v(try Shop.Item.V.coder.parse(json: json)) }\n                if json.isObject && Shop.has(json, [\"a\", \"b\"]) { return .b(try Shop.Item.B.coder.parse(json: json)) }\n                if json.isObject && Shop.has(json, [\"a\"]) { return .object(try Shop.Item.Object.coder.parse(json: json)) }\n"
            )
        )
    }

    @Test
    func `only the members that share a test are read in turn`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"anyOf": [{"type": "object", "required": ["a"], "properties": {"a": {"type": "string"}, "b": {"type": "string"}}},
                     {"type": "object", "required": ["a"], "properties": {"a": {"type": "integer"}, "c": {"type": "string"}}},
                     {"type": "object", "required": ["d"], "properties": {"d": {"type": "string"}}}]}}
            """#
        )

        #expect(
            text.contains(
                "                if json.isObject && Shop.has(json, [\"a\"]) {\n                    do throws(JSON.Error) {\n                        return .b(try Shop.Item.B.coder.parse(json: json))\n                    } catch {}\n                }\n                if json.isObject && Shop.has(json, [\"a\"]) { return .c("
            )
        )
        #expect(text.contains(#"                if json.isObject && Shop.has(json, ["d"]) { return .d("#))
    }

    @Test
    func `lists in a union are named by what their items are called`() throws {
        let text = try Shop.item(
            ##"""
            {"Item": {"anyOf": [{"type": "array",
                         "items": {"type": "object", "properties": {"title": {"type": "string"}, "k": {"type": "string", "enum": ["told"]}}}},
                     {"type": "array", "items": {"type": "object", "properties": {"z": {"type": "string"}}, "title": "Named one"}},
                     {"type": "array",
                         "items": {"allOf": [{"$ref": "#/components/schemas/Obj"}, {"type": "object", "properties": {"q": {"type": "string"}}}]}},
                     {"type": "array", "items": {"type": "object", "properties": {"w": {"type": "string"}}}},
                     {"type": "array", "items": {"type": "boolean"}},
                     {"type": "array", "items": {"type": "array", "items": {"type": "boolean"}}},
                     {"type": "array", "items": {}},
                     {"type": "array", "items": {"$ref": "#/components/schemas/Free"}}]},
             "Obj": {"type": "object", "properties": {"o": {"type": "string"}}},
             "Free": {}}
            """##
        )

        #expect(
            text.contains(
                "        indirect case toldList([Shop.Item.ToldList])\n        indirect case namedOneList([Shop.Item.NamedOneList])\n        indirect case objList([Shop.Item.ObjList])\n        indirect case objectList([Shop.Item.ObjectList])\n        indirect case flagList([Bool])\n        indirect case flagLists([[Bool]])\n        indirect case anyList([JSON])\n        indirect case freeList([JSON])\n"
            )
        )
    }

    @Test
    func `texts in a union are named by their format, their one value or their choice`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"anyOf": [{"type": "string", "format": "byte"},
                     {"type": "string", "format": "weird-thing"},
                     {"type": "string"},
                     {"type": "string", "enum": ["one-x"]},
                     {"type": "string", "enum": ["p", "q"]},
                     {"type": "string", "enum": [null]}]}}
            """#
        )

        #expect(
            text.contains(
                "        indirect case bytes(IETF.RFC.`4648`.Base64.Bytes)\n        indirect case weirdThing(String)\n        indirect case text(String)\n        indirect case oneX(String)\n        indirect case choice(Shop.Item.Choice)\n        indirect case empty(String)\n"
            )
        )
    }

    @Test
    func `a member that is alone of its kind is named by that kind`() throws {
        let text = try Shop.item(
            ##"""
            {"Item": {"anyOf": [{"type": "string", "format": "byte"},
                     {"type": "integer"},
                     {"type": "number"},
                     {"type": "boolean"},
                     {"type": "array", "items": {"type": "string"}},
                     {},
                     {"$ref": "#/components/schemas/Free"}]},
             "Free": {}}
            """##
        )

        #expect(
            text.contains(
                "        indirect case text(IETF.RFC.`4648`.Base64.Bytes)\n        indirect case integer(Int64)\n        indirect case number(Double)\n        indirect case flag(Bool)\n        indirect case list([String])\n        indirect case free(JSON)\n"
            )
        )
        #expect(text.contains("if true { return .free(try JSON.coder.parse(json: json)) }"))
    }

    @Test
    func `a member that says it is deleted is named so`() throws {
        let text = try Shop.item(
            ##"""
            {"Item": {"anyOf": [{"$ref": "#/components/schemas/A"}, {"$ref": "#/components/schemas/B"}]},
             "A": {"type": "object",
                 "required": ["object"],
                 "properties": {"object": {"type": "string", "enum": ["customer"]}, "id": {"type": "string"}}},
             "B": {"type": "object",
                 "required": ["object", "deleted"],
                 "properties": {"object": {"type": "string", "enum": ["customer"]}, "deleted": {"type": "boolean", "enum": [true]}}}}
            """##
        )

        #expect(text.contains("indirect case customer(Shop.A)\n        indirect case deletedCustomer(Shop.B)"))
    }

    @Test
    func `members with one fixed object are named by their schemas`() throws {
        let text = try Shop.item(
            ##"""
            {"Item": {"anyOf": [{"$ref": "#/components/schemas/A"}, {"$ref": "#/components/schemas/B"}]},
             "A": {"type": "object",
                 "required": ["object"],
                 "properties": {"object": {"type": "string", "enum": ["customer"]}, "id": {"type": "string"}}},
             "B": {"type": "object",
                 "required": ["object"],
                 "properties": {"object": {"type": "string", "enum": ["customer"]}, "z": {"type": "string"}}}}
            """##
        )

        #expect(text.contains("indirect case a(Shop.A)\n        indirect case b(Shop.B)"))
    }

    @Test
    func `a text and what it may be expanded to are one type, and no other choice is`() throws {
        let text = try Shop.item(
            ##"""
            {"Item": {"type": "object",
                 "properties": {"a": {"anyOf": [{"type": "string"}, {"$ref": "#/components/schemas/Obj"}], "x-expansionResources": {"oneOf": []}},
                     "b": {"anyOf": [{"type": "string"}, {"$ref": "#/components/schemas/Obj"}, {"$ref": "#/components/schemas/Obj2"}],
                         "x-expansionResources": {"oneOf": []}},
                     "c": {"anyOf": [{"type": "integer"}, {"$ref": "#/components/schemas/Obj"}], "x-expansionResources": {"oneOf": []}}}},
             "Obj": {"type": "object", "properties": {"o": {"type": "string"}}},
             "Obj2": {"type": "object", "properties": {"p": {"type": "string"}}}}
            """##
        )

        #expect(text.contains("public var a: Shop.Expandable<Shop.Obj>?\n        public var b: Shop.Item.B?\n        public var c: Shop.Item.C?"))
    }
}

extension `OpenAPI.Generator.Types Tests` {

    private static let schemas =
        #"{"Item": {"type": "object", "properties": {"a": {"type": "string"}}}, "More": {"type": "object", "properties": {"b": {"type": "string"}}}, "Pick": {"anyOf": [{"type": "string"}, {"type": "integer"}]}}"#

    private static let item = ##"{"$ref": "#/components/schemas/Item"}"##

    private static func output(_ profile: OpenAPI.Generator.Profile, record: OpenAPI.Generator.Record = .init()) throws -> OpenAPI.Generator.Output {
        try Shop.output(paths: #"{"/item": {"get": \#(Shop.operation(reply: item))}}"#, schemas: schemas, profile: profile, record: record)
    }

    private static func refusals(_ profile: OpenAPI.Generator.Profile) -> [String] { refusals { try output(profile) } }

    private static func refusals(_ written: () throws -> Any) -> [String] {
        let error = #expect(throws: OpenAPI.Generator.Error.self) { _ = try written() }
        guard case .profile(let refusals)? = error else { return [] }
        return refusals.map(\.description)
    }

    @Test
    func `the profile's own records are written after the types the calls reach`() throws {
        let output = try Self.output(.init(namespace: "Shop", records: ["More", "Pick"]))
        #expect(output.record.types == ["Item": "Item", "More": "More", "Pick": "Pick"])
        #expect(output.types["Types.Pick"]?.contains("public enum Pick: ") == true)
        #expect(output.types["Types.More"]?.contains("public struct More: ") == true)
    }

    @Test
    func `a schema that the profile names or asks for and the description lacks is refused`() {
        let unknown = ": nothing the generator writes has this entry"
        #expect(Self.refusals(.init(namespace: "Shop", records: ["Gone"])) == ["types Gone\(unknown)"])
        #expect(Self.refusals(.init(namespace: "Shop", types: ["Gone": "Lost"])) == ["types Gone\(unknown)"])
        #expect(Self.refusals(.init(namespace: "Shop", types: ["Gone": "Lost"], records: ["Gone"])) == ["types Gone\(unknown)"])
        #expect(Self.refusals(.init(namespace: "Shop", values: ["More": ["b": ["x"]]])) == ["values More\(unknown)"])
    }

    @Test
    func `a type name that is taken, reserved or no name is refused`() {
        let taken = ": the name is already used at its place"
        #expect(Self.refusals(.init(namespace: "Shop", types: ["Item": "Same", "More": "Same"], records: ["More"])) == ["types More\(taken)"])
        #expect(Self.refusals(.init(namespace: "Shop", types: ["Item": "API"])) == ["types Item\(taken)"])
        #expect(Self.refusals(.init(namespace: "Shop", types: ["Item": "item"])) == ["types Item: the name is not a Swift name in the generator's form"])
    }

    private static let tag = ##"{"$ref": "#/components/schemas/Tag"}"##

    private static func types(_ kept: String, beside schemas: String = "") throws -> OpenAPI.Map<String> {
        let content = #"{"application/xml": {"schema": \#(tag)}}"#
        return try Shop.output(
            paths: #"{"/a": {"get": \#(Shop.operation(reply: tag))}, "/b": {"get": {"responses": {"200": {"description": "", "content": \#(content)}}}}}"#,
            schemas: #"{\#(schemas)"Tag": {"type": "object", "xml": {"name": "Tag"}, "properties": {"k": {"type": "string"}}}}"#,
            record: .init(types: ["Tag": "Tag", "Tag (xml)": kept])
        ).record.types
    }

    @Test(arguments: [("Mark", "Mark"), ("Tag", "TagXML"), ("no name", "TagXML")])
    func `the second type of a schema keeps the name of the record, unless that is taken or no name`(kept: String, name: String) throws {
        #expect(try Self.types(kept) == ["Tag": "Tag", "Tag (xml)": name])
    }

    @Test
    func `the second type of a schema does not take the name of another schema`() throws {
        #expect(try Self.types("Tag", beside: #""TagXML": {"type": "string"}, "#) == ["Tag": "Tag", "Tag (xml)": "TagXML2"])
    }

    @Test
    func `a type asked for by the profile is XML only where every body and reply is`() throws {
        let content = #"{"application/xml": {"schema": \#(Self.tag)}}"#
        let schemas = #"{"Tag": {"type": "object", "xml": {"name": "Tag"}, "properties": {"k": {"type": "string"}}}, "More": {"type": "object", "properties": {"b": {"type": "string"}}}}"#
        let body = #"{"post": {"requestBody": {"content": \#(content)}, "responses": {"default": {"description": "", "content": \#(content)}}}}"#
        let profile = OpenAPI.Generator.Profile(namespace: "Shop", records: ["More"])
        let alone = try Shop.output(paths: #"{"/a": \#(body)}"#, schemas: schemas, profile: profile)
        let mixed = try Shop.output(paths: #"{"/a": \#(body), "/b": {"get": \#(Shop.operation(reply: Self.tag))}}"#, schemas: schemas, profile: profile)
        let json = #"{"application/json": {"schema": \#(Self.tag)}}"#
        let asked = #"{"post": {"requestBody": {"content": \#(json)}, "responses": {"default": {"description": "", "content": \#(content)}}}}"#
        let sent = try Shop.output(paths: #"{"/a": \#(asked)}"#, schemas: schemas, profile: profile)
        #expect(sent.types["Types.More"]?.contains("JSON.Coded") == true)
        #expect(alone.types["Types.More"]?.contains("XML.Coded") == true)
        #expect(mixed.types["Types.More"]?.contains("JSON.Coded") == true)
    }

    private static func told(_ values: OpenAPI.Map<OpenAPI.Map<[String]>>, discriminator: String = "") throws -> String {
        let members = ["Left", "Right", "Fixed"].map { ##"{"$ref": "#/components/schemas/\##($0)"}"## }.joined(separator: ", ")
        let schemas = #"""
            {"Item": {"anyOf": [\#(members)]\#(discriminator)},
             "Left": {"type": "object", "required": ["a"], "properties": {"type": {"type": "string"}, "a": {"type": "string"}}},
             "Right": {"type": "object", "properties": {"type": {"type": "string"}}},
             "Fixed": {"type": "object", "required": ["type"], "properties": {"type": {"type": "string", "enum": ["f"]}}}}
            """#
        let output = try Shop.output(
            paths: #"{"/item": {"get": \#(Shop.operation(reply: item))}}"#,
            schemas: schemas,
            profile: .init(namespace: "Shop", values: values)
        )
        return try #require(output.types["Types.Item"])
    }

    private static let read = """
                        if json.isObject && (json["type"] == .string("x") || json["type"] == .string("y")) { return .left(try Shop.Left.coder.parse(json: json)) }
                        if json.isObject && json["type"] == .string("f") { return .fixed(try Shop.Fixed.coder.parse(json: json)) }
                        if json.isObject && json["type"] == .string("z") { return .right(try Shop.Right.coder.parse(json: json)) }
                        return .other(json)

        """

    @Test
    func `the values the profile states tell the members of a union apart`() throws {
        #expect(try Self.told(["Left": ["type": ["x", "y"]], "Right": ["type": ["z"]]]).contains(Self.read))
    }

    @Test
    func `the discriminator tells members apart by name and by reference, unless the profile does`() throws {
        let mapping = ##""x": "#/components/schemas/Left", "y": "Left", "z": "other.json#/components/schemas/Right", "n": "Else""##
        let stated = #", "discriminator": {"propertyName": "type", "mapping": {\#(mapping)}}"#
        #expect(try Self.told([:], discriminator: stated).contains(Self.read))
        #expect(try Self.told(["Left": ["type": ["w"]]], discriminator: stated).contains(#"if json.isObject && json["type"] == .string("w") { return .left("#))
    }

    @Test
    func `a value the profile states for a property that is not there is refused`() {
        #expect(
            Self.refusals { try Self.told(["Left": ["b": ["x"], "type": []]]) } == [
                "values Left.b: nothing the generator writes has this entry", "values Left.type: nothing the generator writes has this entry",
            ]
        )
    }

    private static func described(_ soap: String) throws -> OpenAPI.Generator.Output {
        let value = try `OpenAPI.Generator.Profile Tests`.value(
            """
            {"openapi": "3.1.0", "info": {"title": "t", "version": "1"}, "x-soap": {\(soap)}, "paths": {}, "components": {"schemas":
             {"a/b~c": {"type": "object", "properties": {"Why": {"type": "string", "properties": {"w": {"type": "string"}}}}}}}}
            """
        )
        return try OpenAPI.Generator(try OpenAPI.Document(value), profile: .init(namespace: "Shop")).output()
    }

    @Test
    func `the detail of a fault is the type its schema has, or open XML`() throws {
        let output = try Self.described(#""version": "1.1", "fault": "a/b~c""#)
        #expect(output.types["Types.Fault"]?.contains("public typealias Fault = W3C.SOAP.Fault<Shop.ABC>") == true)
        #expect(output.types["Types.ABC"]?.contains("XML.Coded") == true)
        #expect(output.gaps.map(\.description) == ["property without a type: Fault detail.Why.w"])
        for soap in [#""version": "1.1""#, #""version": "1.1", "fault": "none""#] {
            #expect(try Self.described(soap).types["Types.Fault"]?.contains("public typealias Fault = W3C.SOAP.Fault<XML>") == true)
        }
    }

    @Test
    func `two schemas that are spelled alike have two types`() throws {
        let schemas = #"{"order_item": {"type": "object", "properties": {"a": {"type": "string"}}}, "order-item": {"type": "object", "properties": {"b": {"type": "string"}}}}"#
        let replies = ["order_item", "order-item"].enumerated().map { place, name in
            #""/\#(place == 0 ? "a" : "b")": {"get": \#(Shop.operation(reply: ##"{"$ref": "#/components/schemas/\##(name)"}"##))}"#
        }
        let output = try Shop.output(paths: "{\(replies.joined(separator: ", "))}", schemas: schemas)

        #expect(output.record.types == ["order_item": "OrderItem", "order-item": "OrderItem2"])
    }

    @Test
    func `a schema without a type of its own is written at each place that names it`() throws {
        let text = try Shop.item(
            ##"""
            {"Words": {"type": "array", "items": {"type": "string"}},
             "Item": {"type": "object", "properties": {"one": {"$ref": "#/components/schemas/Words"}, "other": {"$ref": "#/components/schemas/Words"}}}}
            """##
        )

        #expect(text.contains("public var one: [String]?\n        public var other: [String]?\n"))
    }

    @Test
    func `a member told by a key that begins with a digit does not give its type the name of its case`() throws {
        let member = #"{"type": "object", "required": ["1"], "additionalProperties": false, "properties": {"1": {"type": "object", "properties": {"a": {"type": "string"}}}}}"#
        let text = try Shop.item(#"{"Item": {"oneOf": [\#(member)]}}"#)

        #expect(text.contains("indirect case _1(Shop.Item._1_2)\n"))
    }
}
