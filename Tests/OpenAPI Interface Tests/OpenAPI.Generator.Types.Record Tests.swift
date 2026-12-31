import OpenAPI_Interface
import Testing

@Suite struct `OpenAPI.Generator.Types.Record Tests` {

    typealias Shop = `OpenAPI Interface Tests`
}

extension `OpenAPI.Generator.Types.Record Tests` {

    @Test
    func `the properties are written with the vendor's keys, the ones the caller must give first`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "required": ["null1", "id"],
                 "properties": {"a_b": {"type": "string"},
                     "aB": {"type": "string"},
                     "x-y": {"type": "string"},
                     "id": {"type": "string"},
                     "null1": {"type": ["string", "null"]},
                     "null2": {"type": ["string", "null"]}},
                 "additionalProperties": {"type": "integer"}}}
            """#
        )

        #expect(
            text
                == #"""
                import Coder_Macros
                public import JSON
                public import JSON_Macros

                extension Shop {
                    @Coded(keys: .snake, nulls: .omitted)
                    public struct Item: Hashable, Sendable, JSON.Coded {
                        public var id: String
                        @Named("a_b")
                        public var aB2: String?
                        @Named("aB")
                        public var aB: String?
                        @Named("x-y")
                        public var xY: String?
                        public var null1: String?
                        public var null2: String?
                        @Rest
                        public var additional: [String: Int64]

                        public init(id: String, aB2: String? = nil, aB: String? = nil, xY: String? = nil, null1: String? = nil, null2: String? = nil, additional: [String: Int64] = [:]) {
                            self.id = id
                            self.aB2 = aB2
                            self.aB = aB
                            self.xY = xY
                            self.null1 = null1
                            self.null2 = null2
                            self.additional = additional
                        }
                    }
                }

                """#
        )
    }

    @Test
    func `null is written only where every property that may be absent must be sent`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object", "required": ["a", "b"], "properties": {"a": {"type": ["string", "null"]}, "b": {"type": "string"}}}}
            """#
        )

        #expect(text.contains("    @Coded(keys: .snake)\n"))
        #expect(text.contains("public init(b: String, a: String? = nil)"))
    }

    @Test
    func `null is left out where a property may be left out`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object", "required": ["a"], "properties": {"a": {"type": ["string", "null"]}, "b": {"type": "string"}}}}
            """#
        )

        #expect(text.contains("    @Coded(keys: .snake, nulls: .omitted)\n"))
    }

    @Test
    func `fixed values in JSON are types that read and write only that value`() throws {
        let text = try Shop.item(
            #"""
            {"Item": {"type": "object",
                 "required": ["n", "b", "s"],
                 "properties": {"n": {"type": "integer", "enum": [4]},
                     "b": {"type": "boolean", "enum": [false]},
                     "s": {"type": "string", "enum": ["A b"]},
                     "ab": {"type": "boolean", "default": true, "enum": [true]}}}}
            """#
        )

        #expect(
            text
                == #"""
                import Coder_Macros
                public import JSON
                public import JSON_Macros

                extension Shop {
                    @Coded(keys: .snake, nulls: .omitted)
                    public struct Item: Hashable, Sendable, JSON.Coded {
                        public var n: Int64
                        public let b: Shop.Item.B
                        public let s: Shop.Item.S
                        @Absent(Shop.Item.Ab.`true`)
                        public let ab: Shop.Item.Ab

                        public init(n: Int64) {
                            self.n = n
                            self.b = .`false`
                            self.s = .aB
                            self.ab = .`true`
                        }

                        private init(n: Int64, b: Shop.Item.B, s: Shop.Item.S, ab: Shop.Item.Ab) {
                            self.n = n
                            self.b = b
                            self.s = s
                            self.ab = ab
                        }
                    }
                }

                extension Shop.Item.B {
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

                extension Shop.Item.S {
                    public var description: String { rawValue }
                }

                extension Shop.Item.Ab {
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

                extension Shop.Item {
                    public enum B: Hashable, Sendable, JSON.Coded {
                        case `false`
                    }
                }

                extension Shop.Item {
                    public enum S: String, Hashable, Sendable, JSON.Coded, CustomStringConvertible {
                        case aB = "A b"
                    }
                }

                extension Shop.Item {
                    public enum Ab: Hashable, Sendable, JSON.Coded {
                        case `true`
                    }
                }

                """#
        )
    }

    @Test
    func `only a text is fixed in a form`() throws {
        let text = try Shop.request(
            #"""
            {"type": "object",
             "required": ["b", "s"],
             "properties": {"b": {"type": "boolean", "enum": [true]},
                 "s": {"type": "string", "enum": ["A b"]},
                 "d": {"type": "string", "enum": ["m"], "default": "m"}}}
            """#
        )

        #expect(text.contains("public var b: Bool\n"))
        #expect(text.contains("public let s: Shop.API.Item.Request.Create.S"))
        #expect(text.contains("@Absent(Shop.API.Item.Request.Create.D.m)"))
        #expect(text.contains(#"case aB = "A b""#))
    }

    @Test
    func `a multipart body holds its files, its families of files and its values`() throws {
        let text = try Shop.request(
            #"""
            {"type": "object",
             "required": ["file", "file{n}", "id"],
             "properties": {"file": {"type": "string", "format": "binary"},
                 "files": {"type": "array", "items": {"type": "string", "format": "binary"}},
                 "opt": {"type": "string", "format": "binary"},
                 "file{n}": {"type": "string", "format": "binary"},
                 "img_{n}_x": {"type": "string", "format": "binary"},
                 "values": {"type": "string"},
                 "id": {"type": "string"},
                 "meta": {"type": "object", "properties": {"a": {"type": "string"}}},
                 "self": {"type": "string", "format": "binary"}}}
            """#,
            as: "multipart/form-data"
        )

        #expect(
            text
                == #"""
                public import Form
                public import Form_Macros
                public import HTTP
                public import HTTP_Router
                public import HTTP_Router_Interface
                public import HTTP_Router_Multipart
                import IETF_RFC_9110
                public import Interface
                public import JSON
                public import JSON_Macros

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
                        HTTP.Body.multipart(Shop.API.Item.Request.Create.self)
                    }
                }

                extension Shop.API.Item {
                    public enum Request {}
                }

                extension Shop.API.Item.Request {
                    public struct Create: Hashable, Sendable, HTTP.Body.Multipart.Upload {
                        public var file: HTTP.Body.Multipart.File
                        public var fileN: [String: HTTP.Body.Multipart.File]
                        public var id: String
                        public var filesValue: [HTTP.Body.Multipart.File]
                        public var opt: HTTP.Body.Multipart.File?
                        public var imgNX: [String: HTTP.Body.Multipart.File]
                        public var `self`: HTTP.Body.Multipart.File?
                        public var values: String?
                        public var meta: Shop.Encoded<Shop.API.Item.Request.Create.Values.Meta>?

                        public init(file: HTTP.Body.Multipart.File, fileN: [String: HTTP.Body.Multipart.File], id: String, filesValue: [HTTP.Body.Multipart.File] = [], opt: HTTP.Body.Multipart.File? = nil, imgNX: [String: HTTP.Body.Multipart.File] = [:], self _self: HTTP.Body.Multipart.File? = nil, values: String? = nil, meta: Shop.Encoded<Shop.API.Item.Request.Create.Values.Meta>? = nil) {
                            self.file = file
                            self.fileN = fileN
                            self.id = id
                            self.filesValue = filesValue
                            self.opt = opt
                            self.imgNX = imgNX
                            self.`self` = _self
                            self.values = values
                            self.meta = meta
                        }
                    }
                }

                extension Shop.API.Item.Request.Create.Values {
                    @Coded(keys: .snake, nulls: .omitted)
                    public struct Meta: Hashable, Sendable, JSON.Coded {
                        public var a: String?

                        public init(a: String? = nil) {
                            self.a = a
                        }
                    }
                }

                extension Shop.API.Item.Request.Create {
                    public init?(values: Values, files: [String: [HTTP.Body.Multipart.File]]) {
                        guard let file = files["file"]?.first else { return nil }
                        var fileN: [String: HTTP.Body.Multipart.File] = [:]
                        var imgNX: [String: HTTP.Body.Multipart.File] = [:]
                        for (partName, sent) in files {
                            guard let sent = sent.first, partName != "file", partName != "files", partName != "opt", partName != "self" else { continue }
                            if partName.hasPrefix("img_") && partName.hasSuffix("_x") {
                                imgNX[partName] = sent
                            } else if partName.hasPrefix("file") {
                                fileN[partName] = sent
                            }
                        }
                        guard !fileN.isEmpty else { return nil }
                        self.init(file: file, fileN: fileN, id: values.id, filesValue: files["files"] ?? [], opt: files["opt"]?.first, imgNX: imgNX, self: files["self"]?.first, values: values.values, meta: values.meta)
                    }

                    public var values: Values { .init(id: id, values: values, meta: meta) }

                    public var files: [String: [HTTP.Body.Multipart.File]] {
                        var parts: [String: [HTTP.Body.Multipart.File]] = [:]
                        parts["file"] = [file]
                        if !filesValue.isEmpty { parts["files"] = filesValue }
                        parts["opt"] = opt.map { [$0] }
                        for (partName, sent) in fileN { parts[partName] = [sent] }
                        for (partName, sent) in imgNX { parts[partName] = [sent] }
                        parts["self"] = self.`self`.map { [$0] }
                        return parts
                    }

                    public static var contentTypes: [String: String] { ["meta": "application/json"] }
                }

                extension Shop.API.Item.Request.Create {
                    @Form(keys: .snake, arrays: .repeated)
                    public struct Values: Hashable, Sendable, Form.Coded {
                        public var id: String
                        public var values: String?
                        public var meta: Shop.Encoded<Shop.API.Item.Request.Create.Values.Meta>?

                        public init(id: String, values: String? = nil, meta: Shop.Encoded<Shop.API.Item.Request.Create.Values.Meta>? = nil) {
                            self.id = id
                            self.values = values
                            self.meta = meta
                        }
                    }
                }

                """#
        )
    }

    @Test
    func `the narrowest pattern of a multipart body is tried first`() throws {
        let text = try Shop.request(
            #"""
            {"type": "object",
             "properties": {"a{n}": {"type": "string", "format": "binary"},
                 "abc{n}": {"type": "string", "format": "binary"},
                 "ab{n}": {"type": "string", "format": "binary"}}}
            """#,
            as: "multipart/form-data"
        )

        #expect(
            text.contains(
                "            if partName.hasPrefix(\"abc\") {\n                abcN[partName] = sent\n            } else if partName.hasPrefix(\"ab\") {\n                abN[partName] = sent\n            } else if partName.hasPrefix(\"a\") {\n                aN[partName] = sent\n            }\n"
            )
        )
    }

    @Test
    func `a multipart body of one file has no values`() throws {
        let text = try Shop.request(
            #"""
            {"type": "object", "required": ["file"], "properties": {"file": {"type": "string", "format": "binary"}}}
            """#,
            as: "multipart/form-data"
        )

        #expect(text.contains("        guard let file = files[\"file\"]?.first else { return nil }\n        self.init(file: file)\n"))
        #expect(text.contains("public var values: Values { .init() }"))
    }

    @Test
    func `a value to choose from in a form has no case for another`() throws {
        let text = try Shop.request(
            #"""
            {"type": "object", "properties": {"s": {"type": "string", "enum": ["a", "B c"]}, "d": {"type": "string", "enum": ["a", "b", ""]}}}
            """#
        )

        #expect(text.contains("    public enum S: String, Hashable, Sendable, Form.Coded, CustomStringConvertible {\n        case a\n        case bC = \"B c\"\n    }\n"))
        #expect(text.contains("public var d: Shop.Change<Shop.API.Item.Request.Create.D>?"))
    }

    @Test
    func `two keys that are spelled alike have two names, and so have their types`() throws {
        let object = #"{"type": "object", "properties": {"v": {"type": "string"}}}"#
        let text = try Shop.item(#"{"Item": {"type": "object", "properties": {"a_b": \#(object), "a-b": \#(object)}}}"#)

        #expect(text.contains("public var aB: Shop.Item.AB?\n"))
        #expect(text.contains("public var aB2: Shop.Item.AB2?\n"))
    }

    @Test
    func `two files that are spelled alike have two names`() throws {
        let file = #"{"type": "string", "format": "binary"}"#
        let text = try Shop.request(#"{"type": "object", "properties": {"a_b": \#(file), "a-b": \#(file)}}"#, as: "multipart/form-data")

        #expect(text.contains("public init(aB: HTTP.Body.Multipart.File? = nil, aBValue: HTTP.Body.Multipart.File? = nil)"))
    }

    @Test
    func `a family of files that are each a list may be left out`() throws {
        let files = #"{"type": "array", "items": {"type": "string", "format": "binary"}}"#
        let text = try Shop.request(#"{"type": "object", "properties": {"pic{n}": \#(files)}}"#, as: "multipart/form-data")

        #expect(text.contains("public init(picN: [String: HTTP.Body.Multipart.File] = [:])"))
        #expect(!text.contains("guard !picN.isEmpty"))
    }

    @Test
    func `a secret sent beside a file is hidden`() throws {
        let text = try Shop.request(
            #"{"type": "object", "properties": {"file": {"type": "string", "format": "binary"}, "key": {"type": "string", "x-sensitive": true}}}"#,
            as: "multipart/form-data"
        )

        #expect(text.contains("extension Shop.API.Item.Request.Create: Swift.CustomReflectable {"))
        #expect(text.contains(#"                "key": key.map { _ in "hidden" } as Any,"# + "\n"))
    }

    @Test
    func `two prefixes of headers that are spelled alike have two names`() throws {
        let parameters = ["X-Tag-*", "X_Tag_*"].map { #"{"in": "header", "name": "\#($0)", "schema": {"type": "string"}}"# }.joined(separator: ", ")
        let output = try Shop.output(paths: #"{"/item": {"get": {"parameters": [\#(parameters)], "responses": {}}}}"#)

        #expect(output.contracts["API.Item"]?.contains("public init(xTag: [String: String] = [:], xTagFields: [String: String] = [:])") == true)
    }

    @Test
    func `the record lists each type that stands within another`() throws {
        let content = #"{"multipart/form-data": {"schema": {"type": "object", "properties": {"file": {"type": "string", "format": "binary"}}}}}"#
        let fixed = #"{"type": "object", "required": ["kind", "either"], "properties": {"kind": {"type": "string", "enum": ["a"]}, "either": {"anyOf": [{"type": "string"}, {"type": "integer"}]}}}"#
        let post = #"{"parameters": [{"in": "header", "name": "X-Key", "schema": {"type": "string"}}], "requestBody": {"required": true, "content": \#(content)}, "responses": {}}"#
        let output = try Shop.output(
            paths: #"{"/item": {"get": \#(Shop.operation(reply: ##"{"$ref": "#/components/schemas/Item"}"##)), "post": \#(post)}}"#,
            schemas: #"{"Item": \#(fixed)}"#
        )

        #expect(
            output.record.nested == [
                "Shop.Item.Kind", "Shop.Item.Either", "Shop.API.Item.Request.Update", "Shop.API.Item.Request.Update.Values",
                "Shop.API.Item.Request.UpdateHeaders", "Shop.API.Item.Request.UpdateHeaders.Values",
            ]
        )
    }
}

extension `OpenAPI.Generator.Types.Record Tests` {

    @Test
    func `each header is written as its schema says, and those of one prefix as fields`() throws {
        let object = #"{"type": "object", "properties": {"a": {"type": "string"}}}"#
        let headers = [
            #""name": "X-Obj", "schema": \#(object)"#, #""name": "X-List", "schema": {"type": "array"}"#,
            #""name": "X-Objs", "required": true, "schema": {"type": "array", "items": \#(object)}"#,
            #""name": "X-Lists", "schema": {"type": "array", "items": {"type": "array", "items": {"type": "integer"}}}"#,
            #""name": "X-Nums", "schema": {"type": "array", "items": {"type": "integer"}}"#, #""name": "X-Int", "schema": {"type": "integer"}"#,
            #""name": "X-Key", "schema": {"type": "string", "x-sensitive": true}"#, #""name": "values", "schema": {"type": "string"}"#,
            #""name": "X-Star-*", "schema": {"type": "string"}"#, #""name": "names-*", "schema": {"type": "string"}"#,
            #""name": "X-J", "required": true, "content": {"application/json": {"schema": \#(object)}}"#,
            #""name": "X-K", "content": {"application/json": {"schema": {"type": "array", "items": {"type": "string"}}}}"#,
        ]
        let parameters = headers.map { #"{"in": "header", \#($0)}"# }.joined(separator: ", ")
        let output = try Shop.output(paths: #"{"/item": {"get": {"parameters": [\#(parameters)], "responses": {}}}}"#)
        let text = try #require(output.contracts["API.Item"])
        let record = """
                public struct GetHeaders: Hashable, HTTP.Header.Record {
                    public var xObjs: [String]
                    public var xJ: Shop.API.Item.Request.GetHeaders.Values.XJ
                    public var xObj: String?
                    public var xList: [[String: String]]?
                    public var xLists: [String]?
                    public var xNums: [Int64]?
                    public var xInt: Int64?
                    public var xKey: String?
                    public var values: String?
                    public var xK: [String]?
                    public var xStar: [String: String]
                    public var namesFields: [String: String]

                    public init(xObjs: [String], xJ: Shop.API.Item.Request.GetHeaders.Values.XJ, xObj: String? = nil, xList: [[String: String]]? = nil, xLists: [String]? = nil, xNums: [Int64]? = nil, xInt: Int64? = nil, xKey: String? = nil, values: String? = nil, xK: [String]? = nil, xStar: [String: String] = [:], namesFields: [String: String] = [:]) {
                        self.xObjs = xObjs
                        self.xJ = xJ
                        self.xObj = xObj
                        self.xList = xList
                        self.xLists = xLists
                        self.xNums = xNums
                        self.xInt = xInt
                        self.xKey = xKey
                        self.values = values
                        self.xK = xK
                        self.xStar = xStar
                        self.namesFields = namesFields
                    }
            """
        let conversions = #"""
                public static var names: [String] { ["X-Obj", "X-List", "X-Objs", "X-Lists", "X-Nums", "X-Int", "X-Key", "values", "X-J", "X-K"] }
                public static var lists: [String] { ["X-List", "X-Objs", "X-Lists", "X-Nums"] }
                public static var prefixes: [String] { ["X-Star-", "names-"] }

                public init(values: Values, prefixed: [String: [String: String]]) {
                    self.init(xObjs: values.xObjs, xJ: values.xJ.value, xObj: values.xObj, xList: values.xList, xLists: values.xLists, xNums: values.xNums, xInt: values.xInt, xKey: values.xKey, values: values.values, xK: values.xK?.value, xStar: prefixed["X-Star-"] ?? [:], namesFields: prefixed["names-"] ?? [:])
                }

                public var values: Values { .init(xObjs: xObjs, xJ: .init(xJ), xObj: xObj, xList: xList, xLists: xLists, xNums: xNums, xInt: xInt, xKey: xKey, values: values, xK: xK.map { .init($0) }) }

                public var prefixed: [String: [String: String]] { ["X-Star-": xStar, "names-": namesFields] }
            """#
        #expect(text.contains(record))
        #expect(text.contains(conversions))
        #expect(text.contains(#"                "xKey": xKey.map { _ in "hidden" } as Any,"# + "\n"))
    }

    @Test
    func `a schema that only merge patches use keeps its name, also where it holds itself`() throws {
        let body = ##"{"type": "object", "properties": {"part": {"$ref": "#/components/schemas/Part"}}}"##
        let paths = #"{"/item": {"patch": {"requestBody": {"content": {"application/merge-patch+json": {"schema": \#(body)}}}, "responses": {}}}}"#
        let part = ##"{"type": "object", "properties": {"note": {"type": ["string", "null"]}, "part": {"$ref": "#/components/schemas/Part"}}}"##
        let output = try Shop.output(paths: paths, schemas: #"{"Part": \#(part)}"#)

        #expect(output.types.names == ["Types.Part", "Support"])
        #expect(output.types["Types.Part"]?.contains("public var note: JSON.Change<String>\n") == true)
        #expect(output.types["Types.Part"]?.contains("public var part: Shop.Indirect<Shop.Part>?\n") == true)
    }

    @Test
    func `a schema that a parameter and a merge patch use is a type for each`() throws {
        let part = ##"{"schema": {"$ref": "#/components/schemas/Part"}}"##
        let parameter = #"{"name": "part", "in": "query", "content": {"application/json": \#(part)}}"#
        let holder = ##"{"schema": {"type": "object", "properties": {"part": {"$ref": "#/components/schemas/Part"}}}}"##
        let body = #"{"content": {"application/merge-patch+json": \#(holder)}}"#
        let paths = #"{"/item": {"patch": {"parameters": [\#(parameter)], "requestBody": \#(body), "responses": {}}}}"#
        let output = try Shop.output(paths: paths, schemas: #"{"Part": {"type": "object", "properties": {"note": {"type": ["string", "null"]}}}}"#)

        #expect(output.types["Types.Part"]?.contains("public var note: String?\n") == true)
        #expect(output.types["Types.PartPatch"]?.contains("public var note: JSON.Change<String>\n") == true)
    }

    @Test
    func `a schema the profile names keeps its plain type beside a merge patch`() throws {
        let note = #"{"type": "object", "properties": {"note": {"type": ["string", "null"]}}}"#
        let paths = #"{"/item": {"patch": {"requestBody": {"content": {"application/merge-patch+json": {"schema": \#(note)}}}, "responses": {}}}}"#
        let output = try Shop.output(paths: paths, schemas: #"{"Note": \#(note)}"#, profile: .init(namespace: "Shop", records: ["Note"]))

        #expect(output.types["Types.Note"]?.contains("public var note: String?\n") == true)
    }

    @Test
    func `a merge patch in which nothing may be null is written as any other JSON body`() throws {
        let schema = #"{"type": "object", "properties": {"name": {"type": "string"}, "rows": {"type": "array", "items": {"type": "object", "properties": {"note": {"type": ["string", "null"]}}}}}}"#
        let patch = try Shop.request(schema, as: "application/merge-patch+json")
        let plain = try Shop.request(schema, as: "application/json")

        #expect(patch.replacing(#", type: "application", subtype: "merge-patch+json""#, with: "") == plain)
    }
}
