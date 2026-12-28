#if Compiled
    public import JSON
    public import JSON_Macros

    extension Word {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct Holder: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Word.SelfValue?
            public var type: Word.TypeValue?
            public var `protocol`: Word.ProtocolValue?
            public var any: Word.`Any`?
            public var string: Word.String?
            public var optional: Word.Optional?
            public var error: Word.Error?
            public var array: Word.Array?
            public var bool: Word.Bool?
            public var double: Word.Double?
            public var int64: Word.Int64?
            public var set: Word.Set?
            public var hashable: Word.Hashable?
            public var sendable: Word.Sendable?
            public var never: Word.Never?
            public var http: Word.HTTP?
            public var byte: Word.Byte?
            public var xml: Word.XML?
            public var json: Word.JSON?
            public var form: Word.Form?
            public var swift: Word.SwiftValue?
            public var coder: Word.Coder?
            public var codec: Word.Codec?
            public var fields: Word.Fields?
            public var body: Word.Body?
            public var api: Word.APIValue?
            public var path: Word.PathValue?
            public var interface: Word.Interface?
            public var rest: Word.Rest?
            public var named: Word.Named?
            public var coded: Word.Coded?
            public var absent: Word.Absent?
            public var failure: Word.FailureValue?
            public var change: Word.Change?
            public var joined: Word.Joined?
            public var expandable: Word.Expandable?
            public var alternatives: Word.Alternatives?
            public var indirect: Word.Indirect?
            public var nested: Word.Nested?
            public var looped: Word.Looped?
            public var choices: Word.Choices?
            public var ietf: Word.IETF?
            public var word: Word.Holder.WordValue?
            public var choice: Word.Choice?
            public var tag: Word.Tag?
            public var expands: Word.ExpandableValue<Word.String>?

            @inline(never)
            public init(
                self _self: Word.SelfValue? = nil,
                type: Word.TypeValue? = nil,
                protocol: Word.ProtocolValue? = nil,
                any: Word.`Any`? = nil,
                string: Word.String? = nil,
                optional: Word.Optional? = nil,
                error: Word.Error? = nil,
                array: Word.Array? = nil,
                bool: Word.Bool? = nil,
                double: Word.Double? = nil,
                int64: Word.Int64? = nil,
                set: Word.Set? = nil,
                hashable: Word.Hashable? = nil,
                sendable: Word.Sendable? = nil,
                never: Word.Never? = nil,
                http: Word.HTTP? = nil,
                byte: Word.Byte? = nil,
                xml: Word.XML? = nil,
                json: Word.JSON? = nil,
                form: Word.Form? = nil,
                swift: Word.SwiftValue? = nil,
                coder: Word.Coder? = nil,
                codec: Word.Codec? = nil,
                fields: Word.Fields? = nil,
                body: Word.Body? = nil,
                api: Word.APIValue? = nil,
                path: Word.PathValue? = nil,
                interface: Word.Interface? = nil,
                rest: Word.Rest? = nil,
                named: Word.Named? = nil,
                coded: Word.Coded? = nil,
                absent: Word.Absent? = nil,
                failure: Word.FailureValue? = nil,
                change: Word.Change? = nil,
                joined: Word.Joined? = nil,
                expandable: Word.Expandable? = nil,
                alternatives: Word.Alternatives? = nil,
                indirect: Word.Indirect? = nil,
                nested: Word.Nested? = nil,
                looped: Word.Looped? = nil,
                choices: Word.Choices? = nil,
                ietf: Word.IETF? = nil,
                word: Word.Holder.WordValue? = nil,
                choice: Word.Choice? = nil,
                tag: Word.Tag? = nil,
                expands: Word.ExpandableValue<Word.String>? = nil
            ) {
                self.`self` = _self
                self.type = type
                self.`protocol` = `protocol`
                self.any = any
                self.string = string
                self.optional = optional
                self.error = error
                self.array = array
                self.bool = bool
                self.double = double
                self.int64 = int64
                self.set = set
                self.hashable = hashable
                self.sendable = sendable
                self.never = never
                self.http = http
                self.byte = byte
                self.xml = xml
                self.json = json
                self.form = form
                self.swift = swift
                self.coder = coder
                self.codec = codec
                self.fields = fields
                self.body = body
                self.api = api
                self.path = path
                self.interface = interface
                self.rest = rest
                self.named = named
                self.coded = coded
                self.absent = absent
                self.failure = failure
                self.change = change
                self.joined = joined
                self.expandable = expandable
                self.alternatives = alternatives
                self.indirect = indirect
                self.nested = nested
                self.looped = looped
                self.choices = choices
                self.ietf = ietf
                self.word = word
                self.choice = choice
                self.tag = tag
                self.expands = expands
            }
        }
    }

    extension Word.Holder.WordValue {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "self": .`self`
                case "init": .`init`
                case "default": .`default`
                case "type": .type
                case "protocol": .`protocol`
                case "any": .any
                case "string": .string
                case "optional": .optional
                case "error": .error
                case "array": .array
                case "bool": .bool
                case "int64": .int64
                case "set": .set
                case "hashable": .hashable
                case "coder": .coderValue
                case "codec": .codec
                case "fields": .fields
                case "json": .json
                case "form": .form
                case "swift": .swift
                case "body": .body
                case "path": .path
                case "interface": .interface
                case "rest": .rest
                case "named": .named
                case "coded": .coded
                case "nested": .nested
                case "indirect": .indirect
                case "call": .call
                case "model": .model
                case "other": .other
                case "description": .description
                default: .otherValue(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .`self`: "self"
            case .`init`: "init"
            case .`default`: "default"
            case .type: "type"
            case .`protocol`: "protocol"
            case .any: "any"
            case .string: "string"
            case .optional: "optional"
            case .error: "error"
            case .array: "array"
            case .bool: "bool"
            case .int64: "int64"
            case .set: "set"
            case .hashable: "hashable"
            case .coderValue: "coder"
            case .codec: "codec"
            case .fields: "fields"
            case .json: "json"
            case .form: "form"
            case .swift: "swift"
            case .body: "body"
            case .path: "path"
            case .interface: "interface"
            case .rest: "rest"
            case .named: "named"
            case .coded: "coded"
            case .nested: "nested"
            case .indirect: "indirect"
            case .call: "call"
            case .model: "model"
            case .other: "other"
            case .description: "description"
            case .otherValue(let value): value
            }
        }
    }

    extension Word.Holder {
        public enum WordValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case `self`
            case `init`
            case `default`
            case type
            case `protocol`
            case any
            case string
            case optional
            case error
            case array
            case bool
            case int64
            case set
            case hashable
            case coderValue
            case codec
            case fields
            case json
            case form
            case swift
            case body
            case path
            case interface
            case rest
            case named
            case coded
            case nested
            case indirect
            case call
            case model
            case other
            case description
            case otherValue(Swift.String)
        }
    }
#endif
