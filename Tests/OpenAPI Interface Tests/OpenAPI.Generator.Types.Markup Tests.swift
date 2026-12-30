import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Types.Markup Tests` {

    typealias Shop = `OpenAPI Interface Tests`
}

extension `OpenAPI.Generator.Types.Markup Tests` {

    @Test
    func `each kind of member in XML is read and written as its markup says`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "required": ["attrreq", "fixed", "req"],
                 "properties": {"wrapone": {"anyOf": [{"type": "array", "items": {"type": "string", "xml": {"name": "one"}}}, {"type": "null"}]},
                     "map": {"type": "object", "additionalProperties": {"type": "string"}},
                     "mapany": {"type": "object"},
                     "maplist": {"type": "object", "additionalProperties": {"type": "array", "items": {"type": "integer"}}},
                     "ent": {"type": "object", "additionalProperties": {"type": "string"}, "xml": {"x-entries": {"key": "k", "value": "v"}}},
                     "entnamed": {"type": "object", "additionalProperties": {"type": "integer"}, "xml": {"x-entries": {"name": "n", "key": "k", "value": "v"}}},
                     "entnone": {"type": "object",
                         "additionalProperties": {"type": "object", "additionalProperties": {"type": "string"}},
                         "xml": {"x-entries": {"name": "n"}}},
                     "nestent": {"type": "array", "items": {"type": "object", "additionalProperties": {"type": "string"}, "xml": {"x-entries": {"key": "k"}}}},
                     "listany": {"type": "array"},
                     "listbare": {"type": "array", "items": {"type": "array"}},
                     "lists": {"type": "array", "items": {"type": "array", "items": {"type": "string"}}},
                     "listsn": {"type": "array", "items": {"type": "array", "items": {"type": "string"}, "xml": {"name": "inner"}}},
                     "wrapped": {"type": "array", "items": {"type": "string"}, "xml": {"wrapped": true}},
                     "wrapname": {"type": "array", "items": {"type": "string"}, "xml": {"wrapped": true, "name": "W"}},
                     "attr": {"type": "string", "xml": {"attribute": true}},
                     "attrreq": {"type": "string", "xml": {"attribute": true}},
                     "text": {"type": "string", "xml": {"nodeType": "text"}},
                     "renamed": {"type": "integer", "xml": {"name": "Other"}},
                     "maponeof": {"oneOf": [{"type": "object", "additionalProperties": {"type": "string"}}]},
                     "fixed": {"type": "string", "enum": ["f"]},
                     "dflt": {"type": "string", "enum": ["g"], "default": "g"},
                     "opt": {"type": "string"},
                     "req": {"type": "string"}},
                 "xml": {"name": "Item"}}}
            """#,
            as: "application/xml"
        )

        #expect(
            text
                == #"""
                public import XML

                extension Shop {
                    public struct Item: Hashable, Sendable, XML.Coded {
                        public var attrreq: String
                        public let fixed: Shop.Item.Fixed
                        public let dflt: Shop.Item.Dflt
                        public var req: String
                        public var wrapone: [String]?
                        public var map: [String: String]?
                        public var mapany: XML?
                        public var maplist: [String: [Int64]]?
                        public var ent: [String: String]?
                        public var entnamed: [String: Int64]?
                        public var entnone: [String: [String: String]]?
                        public var nestent: [[String: String]]?
                        public var listany: [XML]?
                        public var listbare: [[XML]]?
                        public var lists: [[String]]?
                        public var listsn: [[String]]?
                        public var wrapped: [String]?
                        public var wrapname: [String]?
                        public var attr: String?
                        public var text: String?
                        public var renamed: Int64?
                        public var maponeof: [String: String]?
                        public var opt: String?

                        public init(attrreq: String, req: String, wrapone: [String]? = nil, map: [String: String]? = nil, mapany: XML? = nil, maplist: [String: [Int64]]? = nil, ent: [String: String]? = nil, entnamed: [String: Int64]? = nil, entnone: [String: [String: String]]? = nil, nestent: [[String: String]]? = nil, listany: [XML]? = nil, listbare: [[XML]]? = nil, lists: [[String]]? = nil, listsn: [[String]]? = nil, wrapped: [String]? = nil, wrapname: [String]? = nil, attr: String? = nil, text: String? = nil, renamed: Int64? = nil, maponeof: [String: String]? = nil, opt: String? = nil) {
                            self.attrreq = attrreq
                            self.req = req
                            self.wrapone = wrapone
                            self.map = map
                            self.mapany = mapany
                            self.maplist = maplist
                            self.ent = ent
                            self.entnamed = entnamed
                            self.entnone = entnone
                            self.nestent = nestent
                            self.listany = listany
                            self.listbare = listbare
                            self.lists = lists
                            self.listsn = listsn
                            self.wrapped = wrapped
                            self.wrapname = wrapname
                            self.attr = attr
                            self.text = text
                            self.renamed = renamed
                            self.maponeof = maponeof
                            self.opt = opt
                            self.fixed = .f
                            self.dflt = .g
                        }

                        private init(attrreq: String, fixed: Shop.Item.Fixed, dflt: Shop.Item.Dflt, req: String, wrapone: [String]?, map: [String: String]?, mapany: XML?, maplist: [String: [Int64]]?, ent: [String: String]?, entnamed: [String: Int64]?, entnone: [String: [String: String]]?, nestent: [[String: String]]?, listany: [XML]?, listbare: [[XML]]?, lists: [[String]]?, listsn: [[String]]?, wrapped: [String]?, wrapname: [String]?, attr: String?, text: String?, renamed: Int64?, maponeof: [String: String]?, opt: String?) {
                            self.attrreq = attrreq
                            self.fixed = fixed
                            self.dflt = dflt
                            self.req = req
                            self.wrapone = wrapone
                            self.map = map
                            self.mapany = mapany
                            self.maplist = maplist
                            self.ent = ent
                            self.entnamed = entnamed
                            self.entnone = entnone
                            self.nestent = nestent
                            self.listany = listany
                            self.listbare = listbare
                            self.lists = lists
                            self.listsn = listsn
                            self.wrapped = wrapped
                            self.wrapname = wrapname
                            self.attr = attr
                            self.text = text
                            self.renamed = renamed
                            self.maponeof = maponeof
                            self.opt = opt
                        }
                    }
                }

                extension Shop.Item.Fixed {
                    public var description: String { rawValue }
                }

                extension Shop.Item.Dflt {
                    public var description: String { rawValue }
                }

                extension Shop.Item {
                    public static var markup: XML.Coder<Self> {
                        .init(
                            read: { (xml: XML) throws(XML.Error) in
                                Self(
                                    attrreq: try XML.Member(attribute: "attrreq", String.markup).required(in: xml),
                                    fixed: try XML.Member("fixed", Shop.Item.Fixed.markup).required(in: xml),
                                    dflt: (try XML.Member("dflt", Shop.Item.Dflt.markup).optional(in: xml)) ?? .g,
                                    req: try XML.Member("req", String.markup).required(in: xml),
                                    wrapone: try XML.Member(each: "one", String.markup).optional(in: xml),
                                    map: try XML.Member("map", XML.Coder.dictionary(String.markup)).optional(in: xml),
                                    mapany: try XML.Member("mapany", XML.markup).optional(in: xml),
                                    maplist: try XML.Member("maplist", XML.Coder.dictionary(XML.Coder.list("member", Int64.markup))).optional(in: xml),
                                    ent: try XML.Member(entries: "ent", key: "k", value: "v", String.markup).optional(in: xml),
                                    entnamed: try XML.Member("entnamed", XML.Coder.entries("n", key: "k", value: "v", Int64.markup)).optional(in: xml),
                                    entnone: try XML.Member("entnone", XML.Coder.entries("n", key: "key", value: "value", XML.Coder.dictionary(String.markup))).optional(in: xml),
                                    nestent: try XML.Member(each: "nestent", XML.Coder.entries("entry", key: "k", value: "value", String.markup)).optional(in: xml),
                                    listany: try XML.Member(each: "listany", XML.markup).optional(in: xml),
                                    listbare: try XML.Member(each: "listbare", XML.Coder.list("member", XML.markup)).optional(in: xml),
                                    lists: try XML.Member(each: "lists", XML.Coder.list("member", String.markup)).optional(in: xml),
                                    listsn: try XML.Member(each: "inner", XML.Coder.list("inner", String.markup)).optional(in: xml),
                                    wrapped: try XML.Member("wrapped", XML.Coder.list("wrapped", String.markup)).optional(in: xml),
                                    wrapname: try XML.Member("W", XML.Coder.list("W", String.markup)).optional(in: xml),
                                    attr: try XML.Member(attribute: "attr", String.markup).optional(in: xml),
                                    text: try XML.Member(text: String.markup).optional(in: xml),
                                    renamed: try XML.Member("Other", Int64.markup).optional(in: xml),
                                    maponeof: try XML.Member("maponeof", XML.Coder.dictionary(String.markup)).optional(in: xml),
                                    opt: try XML.Member("opt", String.markup).optional(in: xml)
                                )
                            },
                            write: { (value: Self, xml: inout XML) throws(XML.Error) in
                                try XML.Member(each: "one", String.markup).write(value.wrapone, into: &xml)
                                try XML.Member("map", XML.Coder.dictionary(String.markup)).write(value.map, into: &xml)
                                try XML.Member("mapany", XML.markup).write(value.mapany, into: &xml)
                                try XML.Member("maplist", XML.Coder.dictionary(XML.Coder.list("member", Int64.markup))).write(value.maplist, into: &xml)
                                try XML.Member(entries: "ent", key: "k", value: "v", String.markup).write(value.ent, into: &xml)
                                try XML.Member("entnamed", XML.Coder.entries("n", key: "k", value: "v", Int64.markup)).write(value.entnamed, into: &xml)
                                try XML.Member("entnone", XML.Coder.entries("n", key: "key", value: "value", XML.Coder.dictionary(String.markup))).write(value.entnone, into: &xml)
                                try XML.Member(each: "nestent", XML.Coder.entries("entry", key: "k", value: "value", String.markup)).write(value.nestent, into: &xml)
                                try XML.Member(each: "listany", XML.markup).write(value.listany, into: &xml)
                                try XML.Member(each: "listbare", XML.Coder.list("member", XML.markup)).write(value.listbare, into: &xml)
                                try XML.Member(each: "lists", XML.Coder.list("member", String.markup)).write(value.lists, into: &xml)
                                try XML.Member(each: "inner", XML.Coder.list("inner", String.markup)).write(value.listsn, into: &xml)
                                try XML.Member("wrapped", XML.Coder.list("wrapped", String.markup)).write(value.wrapped, into: &xml)
                                try XML.Member("W", XML.Coder.list("W", String.markup)).write(value.wrapname, into: &xml)
                                try XML.Member(attribute: "attr", String.markup).write(value.attr, into: &xml)
                                try XML.Member(attribute: "attrreq", String.markup).write(value.attrreq, into: &xml)
                                try XML.Member(text: String.markup).write(value.text, into: &xml)
                                try XML.Member("Other", Int64.markup).write(value.renamed, into: &xml)
                                try XML.Member("maponeof", XML.Coder.dictionary(String.markup)).write(value.maponeof, into: &xml)
                                try XML.Member("fixed", Shop.Item.Fixed.markup).write(value.fixed, into: &xml)
                                try XML.Member("dflt", Shop.Item.Dflt.markup).write(value.dflt, into: &xml)
                                try XML.Member("opt", String.markup).write(value.opt, into: &xml)
                                try XML.Member("req", String.markup).write(value.req, into: &xml)
                            }
                        )
                    }
                }

                extension Shop.Item {
                    public enum Fixed: String, Hashable, Sendable, XML.Coded, CustomStringConvertible {
                        case f
                    }
                }

                extension Shop.Item {
                    public enum Dflt: String, Hashable, Sendable, XML.Coded, CustomStringConvertible {
                        case g
                    }
                }

                """#
        )
    }

    @Test
    func `an object whose members are all attributes keeps the other elements`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "properties": {"id": {"type": "string", "xml": {"attribute": true}}},
                 "additionalProperties": {"type": "string"},
                 "xml": {"name": "Item"}}}
            """#,
            as: "application/xml"
        )

        #expect(
            text
                == #"""
                public import XML

                extension Shop {
                    public struct Item: Hashable, Sendable, XML.Coded {
                        public var id: String?
                        public var additional: [String: String]

                        public init(id: String? = nil, additional: [String: String] = [:]) {
                            self.id = id
                            self.additional = additional
                        }
                    }
                }

                extension Shop.Item {
                    public static var markup: XML.Coder<Self> {
                        .init(
                            read: { (xml: XML) throws(XML.Error) in
                                Self(
                                    id: try XML.Member(attribute: "id", String.markup).optional(in: xml),
                                    additional: try XML.Coder.dictionary(String.markup).read(xml)
                                )
                            },
                            write: { (value: Self, xml: inout XML) throws(XML.Error) in
                                try XML.Member(attribute: "id", String.markup).write(value.id, into: &xml)
                                try XML.Coder.dictionary(String.markup).write(value.additional, &xml)
                            }
                        )
                    }
                }

                """#
        )
    }

    @Test
    func `the other elements of any type are open XML or text`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "required": ["id"],
                 "properties": {"id": {"type": "string", "xml": {"attribute": true}}},
                 "additionalProperties": true,
                 "xml": {"name": "Item"}}}
            """#,
            as: "application/xml"
        )

        #expect(text.contains("public var additional: [String: String]"))
    }

    @Test
    func `an object that has an element of its own keeps no other elements`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object", "properties": {"id": {"type": "string"}}, "additionalProperties": {"type": "string"}, "xml": {"name": "Item"}}}
            """#,
            as: "application/xml"
        )

        #expect(!text.contains("additional"))
    }

    @Test
    func `an object that says so keeps the other elements beside its own`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "properties": {"Id": {"type": "string", "xml": {"attribute": true}},
                     "Size": {"type": "string", "xml": {"name": "SizeCode"}},
                     "Parts": {"type": "array", "items": {"type": "string", "xml": {"name": "Part"}}},
                     "Tags": {"type": "array", "items": {"type": "string", "xml": {"name": "Tag"}}, "xml": {"wrapped": true}}},
                 "additionalProperties": {"type": "string", "xml": {"x-beside": true}},
                 "xml": {"name": "Item"}}}
            """#,
            as: "application/xml"
        )

        let rest = #"XML.Coder.dictionary(String.markup, besides: ["SizeCode", "Part", "Tags"])"#
        #expect(text.contains("public var additional: [String: String]\n"))
        #expect(text.contains("additional: try \(rest).read(xml)\n"))
        #expect(text.contains("try \(rest).write(value.additional, &xml)\n"))
    }

    @Test
    func `an object that allows no other elements keeps none`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "properties": {"id": {"type": "string", "xml": {"attribute": true}}},
                 "additionalProperties": false,
                 "xml": {"name": "Item"}}}
            """#,
            as: "application/xml"
        )

        #expect(!text.contains("additional"))
    }

    @Test
    func `the header and the body of an envelope are members within its parts`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "required": ["B"],
                 "properties": {"H": {"type": "array", "items": {"type": "string"}, "xml": {"name": "Head", "x-soap": {"version": "1.1", "part": "header"}}},
                     "B": {"type": "object", "properties": {"a": {"type": "string"}}, "xml": {"x-soap": {"version": "1.2", "part": "body"}}}},
                 "xml": {"name": "Item"}}}
            """#,
            as: "application/xml"
        )

        #expect(text.contains("b: try XML.Member(\"B\", Shop.Item.B.markup, within: W3C.SOAP.Edition.v1_2.body).required(in: xml),\n"))
        #expect(text.contains("h: try XML.Member(\"Head\", XML.Coder.list(\"Head\", String.markup), within: W3C.SOAP.Edition.v1_1.header).optional(in: xml)\n"))
    }

    @Test
    func `a union in XML reads each member in turn where no one element tells them apart`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"oneOf": [{"type": "object", "required": ["a"], "properties": {"a": {"type": "string"}}},
                     {"type": "object", "required": ["b"], "properties": {"b": {"type": "integer"}}},
                     {"type": "string"}],
                 "xml": {"name": "Item"}}}
            """#,
            as: "application/xml"
        )

        #expect(
            text
                == #"""
                public import XML

                extension Shop {
                    public enum Item: Hashable, Sendable, XML.Coded {
                        indirect case a(Shop.Item.A)
                        indirect case b(Shop.Item.B)
                        indirect case text(String)
                        case other(XML)
                    }
                }

                extension Shop.Item.A {
                    public static var markup: XML.Coder<Self> {
                        .init(
                            read: { (xml: XML) throws(XML.Error) in
                                Self(
                                    a: try XML.Member("a", String.markup).required(in: xml)
                                )
                            },
                            write: { (value: Self, xml: inout XML) throws(XML.Error) in
                                try XML.Member("a", String.markup).write(value.a, into: &xml)
                            }
                        )
                    }
                }

                extension Shop.Item.B {
                    public static var markup: XML.Coder<Self> {
                        .init(
                            read: { (xml: XML) throws(XML.Error) in
                                Self(
                                    b: try XML.Member("b", Int64.markup).required(in: xml)
                                )
                            },
                            write: { (value: Self, xml: inout XML) throws(XML.Error) in
                                try XML.Member("b", Int64.markup).write(value.b, into: &xml)
                            }
                        )
                    }
                }

                extension Shop.Item {
                    public static var markup: XML.Coder<Self> {
                        .init(
                            read: { (xml: XML) throws(XML.Error) in
                                do throws(XML.Error) { return .a(try Shop.Item.A.markup.read(xml)) } catch {}
                                do throws(XML.Error) { return .b(try Shop.Item.B.markup.read(xml)) } catch {}
                                do throws(XML.Error) { return .text(try String.markup.read(xml)) } catch {}
                                return .other(xml)
                            },
                            write: { (value: Self, xml: inout XML) throws(XML.Error) in
                                switch value {
                                case .a(let value): try Shop.Item.A.markup.write(value, &xml)
                                case .b(let value): try Shop.Item.B.markup.write(value, &xml)
                                case .text(let value): try String.markup.write(value, &xml)
                                case .other(let value): try XML.markup.write(value, &xml)
                                }
                            }
                        )
                    }
                }

                extension Shop.Item {
                    public struct A: Hashable, Sendable, XML.Coded {
                        public var a: String

                        public init(a: String) {
                            self.a = a
                        }
                    }
                }

                extension Shop.Item {
                    public struct B: Hashable, Sendable, XML.Coded {
                        public var b: Int64

                        public init(b: Int64) {
                            self.b = b
                        }
                    }
                }

                """#
        )
    }

    @Test
    func `a union in XML reads the one element that tells each member`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"oneOf": [{"type": "object", "required": ["a"], "properties": {"a": {"type": "string"}}, "additionalProperties": false},
                     {"type": "object",
                         "required": ["b"],
                         "properties": {"b": {"type": "array", "items": {"type": "string"}}},
                         "additionalProperties": false}],
                 "xml": {"name": "Item"}}}
            """#,
            as: "application/xml"
        )

        #expect(
            text
                == #"""
                public import XML

                extension Shop {
                    public enum Item: Hashable, Sendable, XML.Coded {
                        indirect case a(String)
                        indirect case b([String])
                        case other(XML)
                    }
                }

                extension Shop.Item {
                    public static var markup: XML.Coder<Self> {
                        .init(
                            read: { (xml: XML) throws(XML.Error) in
                                if let value = try XML.Member("a", String.markup).optional(in: xml) { return .a(value) }
                                if let value = try XML.Member(each: "b", String.markup).optional(in: xml) { return .b(value) }
                                return .other(xml)
                            },
                            write: { (value: Self, xml: inout XML) throws(XML.Error) in
                                switch value {
                                case .a(let value): try XML.Member("a", String.markup).write(value, into: &xml)
                                case .b(let value): try XML.Member(each: "b", String.markup).write(value, into: &xml)
                                case .other(let value): try XML.markup.write(value, &xml)
                                }
                            }
                        )
                    }
                }

                """#
        )
    }

    @Test
    func `a form with dotted names writes each member as its markup says`() throws {
        let text = try Shop.request(
            #"""
            {"type": "object",
             "required": ["fixed", "req", "flag"],
             "properties": {"map": {"type": "object", "additionalProperties": {"type": "string"}},
                 "ent": {"type": "object", "additionalProperties": {"type": "string"}, "xml": {"x-entries": {"key": "k", "value": "v"}}},
                 "entn": {"type": "object", "additionalProperties": {"type": "integer"}, "xml": {"x-entries": {"name": "n", "key": "k", "value": "v"}}},
                 "list": {"type": "array", "items": {"type": "string"}},
                 "wrapped": {"type": "array", "items": {"type": "string"}, "xml": {"wrapped": true}},
                 "wrapn": {"type": "array", "items": {"type": "string"}, "xml": {"wrapped": true, "name": "W"}},
                 "fixed": {"type": "string", "enum": ["f"]},
                 "dflt": {"type": "string", "enum": ["g"], "default": "g"},
                 "flag": {"type": "boolean", "enum": [true]},
                 "opt": {"type": "string"},
                 "req": {"type": "string"},
                 "when": {"type": "string", "format": "date"}}}
            """#,
            style: "dotted"
        )

        #expect(
            text
                == #"""
                public import Coder
                public import Form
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
                        HTTP.Body.form(Shop.API.Item.Request.Create.self, in: .dotted, marks: [:])
                    }
                }

                extension Shop.API.Item {
                    public enum Request {}
                }

                extension Shop.API.Item.Request {
                    public struct Create: Hashable, Sendable, Form.Coded {
                        public let fixed: Shop.API.Item.Request.Create.Fixed
                        public let dflt: Shop.API.Item.Request.Create.Dflt
                        public var flag: Bool
                        public var req: String
                        public var map: [String: String]?
                        public var ent: [String: String]?
                        public var entn: [String: Int64]?
                        public var list: [String]?
                        public var wrapped: [String]?
                        public var wrapn: [String]?
                        public var opt: String?
                        public var when: Coder::Coder.Text<IETF.RFC.`3339`.FullDate>?

                        public init(flag: Bool, req: String, map: [String: String]? = nil, ent: [String: String]? = nil, entn: [String: Int64]? = nil, list: [String]? = nil, wrapped: [String]? = nil, wrapn: [String]? = nil, opt: String? = nil, when: Coder::Coder.Text<IETF.RFC.`3339`.FullDate>? = nil) {
                            self.flag = flag
                            self.req = req
                            self.map = map
                            self.ent = ent
                            self.entn = entn
                            self.list = list
                            self.wrapped = wrapped
                            self.wrapn = wrapn
                            self.opt = opt
                            self.when = when
                            self.fixed = .f
                            self.dflt = .g
                        }

                        private init(fixed: Shop.API.Item.Request.Create.Fixed, dflt: Shop.API.Item.Request.Create.Dflt, flag: Bool, req: String, map: [String: String]?, ent: [String: String]?, entn: [String: Int64]?, list: [String]?, wrapped: [String]?, wrapn: [String]?, opt: String?, when: Coder::Coder.Text<IETF.RFC.`3339`.FullDate>?) {
                            self.fixed = fixed
                            self.dflt = dflt
                            self.flag = flag
                            self.req = req
                            self.map = map
                            self.ent = ent
                            self.entn = entn
                            self.list = list
                            self.wrapped = wrapped
                            self.wrapn = wrapn
                            self.opt = opt
                            self.when = when
                        }
                    }
                }

                extension Shop.API.Item.Request.Create.Fixed {
                    public var description: String { rawValue }
                }

                extension Shop.API.Item.Request.Create.Dflt {
                    public var description: String { rawValue }
                }

                extension Shop.API.Item.Request.Create {
                    public static var fields: Shop.Choices<Self> {
                        .init(
                            read: { (node: Form.Node) throws(Form.Error) in
                                Self(
                                    fixed: try Form.Member("fixed", Shop.API.Item.Request.Create.Fixed.fields).read(from: node),
                                    dflt: (try Form.Member("dflt", Form.Optional(Shop.API.Item.Request.Create.Dflt.fields)).read(from: node)) ?? .g,
                                    flag: try Form.Member("flag", Bool.fields).read(from: node),
                                    req: try Form.Member("req", String.fields).read(from: node),
                                    map: try Form.Member("map", Form.Optional(Form.Dictionary(String.fields))).read(from: node),
                                    ent: try Form.Member("ent", Form.Optional(Form.Numbered.entries(Form.Entry(key: "k", value: "v", String.fields)))).read(from: node),
                                    entn: try Form.Member("entn", Form.Optional(Form.Numbered.entries(Form.Entry(key: "k", value: "v", Int64.fields), under: "n"))).read(from: node),
                                    list: try Form.Member("list", Form.Optional(Form.Numbered(String.fields))).read(from: node),
                                    wrapped: try Form.Member("wrapped", Form.Optional(Form.Numbered(String.fields, under: "member"))).read(from: node),
                                    wrapn: try Form.Member("W", Form.Optional(Form.Numbered(String.fields, under: "W"))).read(from: node),
                                    opt: try Form.Member("opt", Form.Optional(String.fields)).read(from: node),
                                    when: try Form.Member("when", Form.Optional(Coder::Coder.Text<IETF.RFC.`3339`.FullDate>.fields)).read(from: node)
                                )
                            },
                            write: { (value: Self, node: inout Form.Node) throws(Form.Error) in
                                var members: [Form.Node.Member] = []
                                try Form.Member("map", Form.Optional(Form.Dictionary(String.fields))).write(value.map, into: &members)
                                try Form.Member("ent", Form.Optional(Form.Numbered.entries(Form.Entry(key: "k", value: "v", String.fields)))).write(value.ent, into: &members)
                                try Form.Member("entn", Form.Optional(Form.Numbered.entries(Form.Entry(key: "k", value: "v", Int64.fields), under: "n"))).write(value.entn, into: &members)
                                try Form.Member("list", Form.Optional(Form.Numbered(String.fields))).write(value.list, into: &members)
                                try Form.Member("wrapped", Form.Optional(Form.Numbered(String.fields, under: "member"))).write(value.wrapped, into: &members)
                                try Form.Member("W", Form.Optional(Form.Numbered(String.fields, under: "W"))).write(value.wrapn, into: &members)
                                try Form.Member("fixed", Shop.API.Item.Request.Create.Fixed.fields).write(value.fixed, into: &members)
                                try Form.Member("dflt", Form.Optional(Shop.API.Item.Request.Create.Dflt.fields)).write(value.dflt, into: &members)
                                try Form.Member("flag", Bool.fields).write(value.flag, into: &members)
                                try Form.Member("opt", Form.Optional(String.fields)).write(value.opt, into: &members)
                                try Form.Member("req", String.fields).write(value.req, into: &members)
                                try Form.Member("when", Form.Optional(Coder::Coder.Text<IETF.RFC.`3339`.FullDate>.fields)).write(value.when, into: &members)
                                node = Form.Node(record: members)
                            }
                        )
                    }
                }

                extension Shop.API.Item.Request.Create {
                    public enum Fixed: String, Hashable, Sendable, Form.Coded, CustomStringConvertible {
                        case f
                    }
                }

                extension Shop.API.Item.Request.Create {
                    public enum Dflt: String, Hashable, Sendable, Form.Coded, CustomStringConvertible {
                        case g
                    }
                }

                """#
        )
    }

    @Test
    func `an object without members reads and writes none`() throws {
        let text = try Shop.request(
            ##"""
            {"type": "object", "properties": {"a": {"type": "object", "properties": {}}, "b": {"$ref": "#/components/schemas/E"}}}
            """##,
            style: "dotted",
            schemas: #"""
                {"E": {"type": "object", "properties": {}}}
                """#
        )

        #expect(
            text
                == #"""
                public import Form
                public import HTTP
                import HTTP_Router_Form
                public import HTTP_Router_Interface
                import IETF_RFC_9110
                public import Interface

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
                        HTTP.Body.form(Shop.API.Item.Request.Create.self, in: .dotted, marks: [:])
                    }
                }

                extension Shop.API.Item {
                    public enum Request {}
                }

                extension Shop.API.Item.Request {
                    public struct Create: Hashable, Sendable, Form.Coded {
                        public var a: [String: String]?
                        public var b: [String: String]?

                        public init(a: [String: String]? = nil, b: [String: String]? = nil) {
                            self.a = a
                            self.b = b
                        }
                    }
                }

                extension Shop.API.Item.Request.Create {
                    public static var fields: Shop.Choices<Self> {
                        .init(
                            read: { (node: Form.Node) throws(Form.Error) in
                                Self(
                                    a: try Form.Member("a", Form.Optional(Form.Dictionary(String.fields))).read(from: node),
                                    b: try Form.Member("b", Form.Optional(Form.Dictionary(String.fields))).read(from: node)
                                )
                            },
                            write: { (value: Self, node: inout Form.Node) throws(Form.Error) in
                                var members: [Form.Node.Member] = []
                                try Form.Member("a", Form.Optional(Form.Dictionary(String.fields))).write(value.a, into: &members)
                                try Form.Member("b", Form.Optional(Form.Dictionary(String.fields))).write(value.b, into: &members)
                                node = Form.Node(record: members)
                            }
                        )
                    }
                }

                """#
        )
    }

    @Test
    func `an object whose only member is fixed is written from its value`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "properties": {"a": {"type": "object", "required": ["k"], "properties": {"k": {"type": "string", "enum": ["only"]}}}},
                 "xml": {"name": "Item"}}}
            """#,
            as: "application/xml"
        )

        #expect(
            text
                == #"""
                public import XML

                extension Shop {
                    public struct Item: Hashable, Sendable, XML.Coded {
                        public var a: Shop.Item.A?

                        public init(a: Shop.Item.A? = nil) {
                            self.a = a
                        }
                    }
                }

                extension Shop.Item.A.K {
                    public var description: String { rawValue }
                }

                extension Shop.Item.A {
                    public static var markup: XML.Coder<Self> {
                        .init(
                            read: { (xml: XML) throws(XML.Error) in
                                Self(
                                    k: try XML.Member("k", Shop.Item.A.K.markup).required(in: xml)
                                )
                            },
                            write: { (value: Self, xml: inout XML) throws(XML.Error) in
                                try XML.Member("k", Shop.Item.A.K.markup).write(value.k, into: &xml)
                            }
                        )
                    }
                }

                extension Shop.Item.A {
                    public enum K: String, Hashable, Sendable, XML.Coded, CustomStringConvertible {
                        case only
                    }
                }

                extension Shop.Item {
                    public static var markup: XML.Coder<Self> {
                        .init(
                            read: { (xml: XML) throws(XML.Error) in
                                Self(
                                    a: try XML.Member("a", Shop.Item.A.markup).optional(in: xml)
                                )
                            },
                            write: { (value: Self, xml: inout XML) throws(XML.Error) in
                                try XML.Member("a", Shop.Item.A.markup).write(value.a, into: &xml)
                            }
                        )
                    }
                }

                extension Shop.Item {
                    public struct A: Hashable, Sendable, XML.Coded {
                        public let k: Shop.Item.A.K

                        public init() {
                            self.k = .only
                        }

                        private init(k: Shop.Item.A.K) {
                            self.k = k
                        }
                    }
                }

                """#
        )
    }
}

extension `OpenAPI.Generator.Types.Markup Tests` {

    @Test
    func `a form with dotted names whose fields are all in the address reads and writes nothing`() throws {
        let schema = #"{"type": "object", "required": ["Action"], "properties": {"Action": {"type": "string", "const": "Ping"}}}"#
        let body = #"{"required": true, "content": {"application/x-www-form-urlencoded": {"x-style": "dotted", "schema": \#(schema)}}}"#
        let output = try Shop.output(paths: #"{"/?Action=Ping": {"post": {"operationId": "Ping", "requestBody": \#(body), "responses": {}}}}"#)
        let text = Shop.all(output).joined()
        let expected = """
                        read: { (_: Form.Node) throws(Form.Error) in
                            Self()
                        },
                        write: { (_: Self, node: inout Form.Node) throws(Form.Error) in
                            let members: [Form.Node.Member] = []
                            node = Form.Node(record: members)
                        }

            """
        #expect(text.contains(expected))
    }

    @Test
    func `a list within a list is read by the name its one form gives its items`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "properties": {"rows": {"type": "array", "items": {"oneOf": [{"type": "array", "items": {"type": "string", "xml": {"name": "cell"}}}]}}}}}
            """#,
            as: "application/xml"
        )

        #expect(text.contains(#"XML.Member(each: "rows", XML.Coder.list("cell", String.markup))"#))
    }
}
