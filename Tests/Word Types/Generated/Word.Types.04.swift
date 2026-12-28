#if Compiled
    public import JSON
    public import JSON_Macros

    extension Word {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct Record: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public let kind: Word.Record.Kind
            public var `self`: Word.Record.SelfValue
            public var `init`: Word.Record.Init?
            public var `default`: Word.Record.Default?
            public var type: Word.Record.TypeValue?
            public var `protocol`: Word.Record.ProtocolValue?
            public var any: Word.Record.`Any`?
            public var string: Word.Record.String?
            public var optional: Word.Record.Optional?
            public var error: Word.Record.Error?
            public var array: Word.Record.Array?
            public var bool: Word.Record.Bool?
            public var int64: Word.Record.Int64?
            public var set: Word.Record.Set?
            public var hashable: Word.Record.Hashable?
            public var coder: Word.Record.CoderValue?
            public var codec: Word.Record.CodecValue?
            public var fields: Word.Record.Fields?
            public var json: Word.Record.Json?
            public var form: Word.Record.Form?
            public var swift: Word.Record.SwiftValue?
            public var body: Word.Record.Body?
            public var path: Word.Record.Path?
            public var interface: Word.Record.Interface?
            public var rest: Word.Record.Rest?
            public var named: Word.Record.Named?
            public var coded: Word.Record.Coded?
            public var nested: Word.Record.Nested?
            public var indirect: Word.Record.Indirect?
            public var call: Word.Record.Call?
            public var model: Word.Record.Model?
            public var other: Word.Record.Other?
            public var description: Word.Record.Description?

            @inline(never)
            public init(
                self _self: Word.Record.SelfValue,
                init: Word.Record.Init? = nil,
                default: Word.Record.Default? = nil,
                type: Word.Record.TypeValue? = nil,
                protocol: Word.Record.ProtocolValue? = nil,
                any: Word.Record.`Any`? = nil,
                string: Word.Record.String? = nil,
                optional: Word.Record.Optional? = nil,
                error: Word.Record.Error? = nil,
                array: Word.Record.Array? = nil,
                bool: Word.Record.Bool? = nil,
                int64: Word.Record.Int64? = nil,
                set: Word.Record.Set? = nil,
                hashable: Word.Record.Hashable? = nil,
                coder: Word.Record.CoderValue? = nil,
                codec: Word.Record.CodecValue? = nil,
                fields: Word.Record.Fields? = nil,
                json: Word.Record.Json? = nil,
                form: Word.Record.Form? = nil,
                swift: Word.Record.SwiftValue? = nil,
                body: Word.Record.Body? = nil,
                path: Word.Record.Path? = nil,
                interface: Word.Record.Interface? = nil,
                rest: Word.Record.Rest? = nil,
                named: Word.Record.Named? = nil,
                coded: Word.Record.Coded? = nil,
                nested: Word.Record.Nested? = nil,
                indirect: Word.Record.Indirect? = nil,
                call: Word.Record.Call? = nil,
                model: Word.Record.Model? = nil,
                other: Word.Record.Other? = nil,
                description: Word.Record.Description? = nil
            ) {
                self.`self` = _self
                self.`init` = `init`
                self.`default` = `default`
                self.type = type
                self.`protocol` = `protocol`
                self.any = any
                self.string = string
                self.optional = optional
                self.error = error
                self.array = array
                self.bool = bool
                self.int64 = int64
                self.set = set
                self.hashable = hashable
                self.coder = coder
                self.codec = codec
                self.fields = fields
                self.json = json
                self.form = form
                self.swift = swift
                self.body = body
                self.path = path
                self.interface = interface
                self.rest = rest
                self.named = named
                self.coded = coded
                self.nested = nested
                self.indirect = indirect
                self.call = call
                self.model = model
                self.other = other
                self.description = description
                self.kind = .record
            }

            private init(
                kind: Word.Record.Kind,
                self _self: Word.Record.SelfValue,
                init: Word.Record.Init?,
                default: Word.Record.Default?,
                type: Word.Record.TypeValue?,
                protocol: Word.Record.ProtocolValue?,
                any: Word.Record.`Any`?,
                string: Word.Record.String?,
                optional: Word.Record.Optional?,
                error: Word.Record.Error?,
                array: Word.Record.Array?,
                bool: Word.Record.Bool?,
                int64: Word.Record.Int64?,
                set: Word.Record.Set?,
                hashable: Word.Record.Hashable?,
                coder: Word.Record.CoderValue?,
                codec: Word.Record.CodecValue?,
                fields: Word.Record.Fields?,
                json: Word.Record.Json?,
                form: Word.Record.Form?,
                swift: Word.Record.SwiftValue?,
                body: Word.Record.Body?,
                path: Word.Record.Path?,
                interface: Word.Record.Interface?,
                rest: Word.Record.Rest?,
                named: Word.Record.Named?,
                coded: Word.Record.Coded?,
                nested: Word.Record.Nested?,
                indirect: Word.Record.Indirect?,
                call: Word.Record.Call?,
                model: Word.Record.Model?,
                other: Word.Record.Other?,
                description: Word.Record.Description?
            ) {
                self.kind = kind
                self.`self` = _self
                self.`init` = `init`
                self.`default` = `default`
                self.type = type
                self.`protocol` = `protocol`
                self.any = any
                self.string = string
                self.optional = optional
                self.error = error
                self.array = array
                self.bool = bool
                self.int64 = int64
                self.set = set
                self.hashable = hashable
                self.coder = coder
                self.codec = codec
                self.fields = fields
                self.json = json
                self.form = form
                self.swift = swift
                self.body = body
                self.path = path
                self.interface = interface
                self.rest = rest
                self.named = named
                self.coded = coded
                self.nested = nested
                self.indirect = indirect
                self.call = call
                self.model = model
                self.other = other
                self.description = description
            }
        }
    }

    extension Word.Record.Kind {
        public var description: Swift.String { rawValue }
    }

    extension Word.Record.SelfValue {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "self": .`self`
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .`self`: "self"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Init {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "init": .`init`
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .`init`: "init"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Default {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "default": .`default`
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .`default`: "default"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.TypeValue {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "type": .type
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .type: "type"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.ProtocolValue {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "protocol": .`protocol`
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .`protocol`: "protocol"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.`Any` {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "any": .any
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .any: "any"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.String {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "string": .string
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .string: "string"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Optional {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "optional": .optional
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .optional: "optional"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "error": .error
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .error: "error"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Array {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "array": .array
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .array: "array"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Bool {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "bool": .bool
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .bool: "bool"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Int64 {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "int64": .int64
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .int64: "int64"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Set {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "set": .set
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .set: "set"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Hashable {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "hashable": .hashable
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .hashable: "hashable"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.CoderValue {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "coder": .coderValue
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .coderValue: "coder"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.CodecValue {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "codec": .codec
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .codec: "codec"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Fields {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "fields": .fields
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .fields: "fields"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Json {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "json": .json
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .json: "json"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Form {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "form": .form
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .form: "form"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.SwiftValue {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "swift": .swift
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .swift: "swift"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Body {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "body": .body
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .body: "body"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Path {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "path": .path
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .path: "path"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Interface {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "interface": .interface
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .interface: "interface"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Rest {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "rest": .rest
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .rest: "rest"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Named {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "named": .named
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .named: "named"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Coded {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "coded": .coded
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .coded: "coded"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Nested {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "nested": .nested
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .nested: "nested"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Indirect {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "indirect": .indirect
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .indirect: "indirect"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Call {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "call": .call
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .call: "call"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Model {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "model": .model
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .model: "model"
            case .other(let value): value
            }
        }
    }

    extension Word.Record.Other {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "other": .other
                default: .otherValue(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .other: "other"
            case .otherValue(let value): value
            }
        }
    }

    extension Word.Record.Description {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "description": .description
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .description: "description"
            case .other(let value): value
            }
        }
    }

    extension Word.Record {
        public enum Kind: Swift.String, Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, CustomStringConvertible {
            case record
        }
    }

    extension Word.Record {
        public enum SelfValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case `self`
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Init: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case `init`
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Default: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case `default`
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum TypeValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case type
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum ProtocolValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case `protocol`
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum `Any`: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case any
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum String: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case string
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Optional: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case optional
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case error
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Array: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case array
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Bool: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case bool
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Int64: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case int64
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Set: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case set
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Hashable: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case hashable
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum CoderValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case coderValue
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum CodecValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case codec
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Fields: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case fields
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Json: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case json
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Form: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case form
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum SwiftValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case swift
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Body: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case body
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Path: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case path
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Interface: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case interface
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Rest: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case rest
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Named: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case named
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Coded: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case coded
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Nested: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case nested
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Indirect: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case indirect
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Call: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case call
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Model: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case model
            case other(Swift.String)
        }
    }

    extension Word.Record {
        public enum Other: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case other
            case otherValue(Swift.String)
        }
    }

    extension Word.Record {
        public enum Description: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case description
            case other(Swift.String)
        }
    }
#endif
