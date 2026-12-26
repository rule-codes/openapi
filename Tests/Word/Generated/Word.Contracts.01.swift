#if Compiled
    public import HTTP
    public import HTTP_Router_Interface
    public import HTTP_Router_JSON
    import IETF_RFC_9110
    public import Interface
    public import JSON
    public import JSON_Macros
    public import Word_Types

    extension WordContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct On: On.Interface, Swift.Sendable {
            public protocol Interface {
                func selfValue(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.SelfValue) async throws(Word.Failure) -> Word.SelfValue
                func `init`(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.Init) async throws(Word.Failure) -> Word.Record
                func `default`(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.Default) async throws(Word.Failure) -> Word.Record
                func typeValue(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.TypeValue) async throws(Word.Failure) -> Word.TypeValue
                func protocolValue(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.ProtocolValue) async throws(Word.Failure) -> Word.ProtocolValue
                func swiftValue(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.SwiftValue) async throws(Word.Failure) -> Word.SwiftValue
                func interfaceValue(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.InterfaceValue) async throws(Word.Failure) -> Word.Interface
                func anyValue(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.AnyValue) async throws(Word.Failure) -> Word.`Any`
                func string(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.String) async throws(Word.Failure) -> Word.String
                func error(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.Error) async throws(Word.Failure) -> Word.Error
                func callValue(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.CallValue) async throws(Word.Failure) -> Word.Record
                func coproductValue(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.CoproductValue) async throws(Word.Failure) -> Word.Record
                func embedValue(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.EmbedValue) async throws(Word.Failure) -> Word.Record
                func embeddingValue(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.EmbeddingValue) async throws(Word.Failure) -> Word.Record
                func modelValue(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.ModelValue) async throws(Word.Failure) -> Word.Record
                func productValue(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.ProductValue) async throws(Word.Failure) -> Word.Record
                func structureValue(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.StructureValue) async throws(Word.Failure) -> Word.Record
                func casesValue(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.CasesValue) async throws(Word.Failure) -> Word.Record
                func foldsValue(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.FoldsValue) async throws(Word.Failure) -> Word.Record
                func prismsValue(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.PrismsValue) async throws(Word.Failure) -> Word.Record
                func input(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.Input) async throws(Word.Failure) -> Word.Record
                func output(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.Output) async throws(Word.Failure) -> Word.Record
                func request(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.Request) async throws(Word.Failure) -> Word.Record
                func reply(`self`: Swift.String, _ request: WordContracts.API.On.RequestValues.Reply) async throws(Word.Failure) -> Word.Record
            }
        }
    }

    extension WordContracts.API.On: HTTP::HTTP.Interface {}

    extension WordContracts.API.On.SelfValue: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "self"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.SelfValue.self)
        }
    }

    extension WordContracts.API.On.`init`: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "init"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.Init.self)
        }
    }

    extension WordContracts.API.On.Default: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "default"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.Default.self)
        }
    }

    extension WordContracts.API.On.TypeValue: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "type"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.TypeValue.self)
        }
    }

    extension WordContracts.API.On.ProtocolValue: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "protocol"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.ProtocolValue.self)
        }
    }

    extension WordContracts.API.On.SwiftValue: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "swift"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.SwiftValue.self)
        }
    }

    extension WordContracts.API.On.InterfaceValue: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "interface"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.InterfaceValue.self)
        }
    }

    extension WordContracts.API.On.AnyValue: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "any"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.AnyValue.self)
        }
    }

    extension WordContracts.API.On.String: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "string"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.String.self)
        }
    }

    extension WordContracts.API.On.Error: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "error"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.Error.self)
        }
    }

    extension WordContracts.API.On.CallValue: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "call"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.CallValue.self)
        }
    }

    extension WordContracts.API.On.CoproductValue: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "coproduct"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.CoproductValue.self)
        }
    }

    extension WordContracts.API.On.EmbedValue: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "embed"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.EmbedValue.self)
        }
    }

    extension WordContracts.API.On.EmbeddingValue: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "embedding"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.EmbeddingValue.self)
        }
    }

    extension WordContracts.API.On.ModelValue: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "model"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.ModelValue.self)
        }
    }

    extension WordContracts.API.On.ProductValue: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "product"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.ProductValue.self)
        }
    }

    extension WordContracts.API.On.StructureValue: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "structure"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.StructureValue.self)
        }
    }

    extension WordContracts.API.On.CasesValue: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "cases"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.CasesValue.self)
        }
    }

    extension WordContracts.API.On.FoldsValue: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "folds"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.FoldsValue.self)
        }
    }

    extension WordContracts.API.On.PrismsValue: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "prisms"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.PrismsValue.self)
        }
    }

    extension WordContracts.API.On.Input: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "input"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.Input.self)
        }
    }

    extension WordContracts.API.On.Output: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "output"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.Output.self)
        }
    }

    extension WordContracts.API.On.Request: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "request"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.Request.self)
        }
    }

    extension WordContracts.API.On.Reply: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .post
            "on"
            \.`self`
            "reply"
            HTTP::HTTP.Body.json(WordContracts.API.On.RequestValues.Reply.self)
        }
    }

    extension WordContracts.API.On {
        public enum RequestValues {}
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct SelfValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.SelfValue.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.SelfValue.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct Init: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.Init.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.Init.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct Default: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.Default.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.Default.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct TypeValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.TypeValue.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.TypeValue.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct ProtocolValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.ProtocolValue.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.ProtocolValue.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct SwiftValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.SwiftValue.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.SwiftValue.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct InterfaceValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.InterfaceValue.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.InterfaceValue.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct AnyValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.AnyValue.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.AnyValue.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct String: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.String.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.String.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.Error.ErrorValue?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.Error.ErrorValue? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct CallValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.CallValue.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.CallValue.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct CoproductValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.CoproductValue.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.CoproductValue.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct EmbedValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.EmbedValue.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.EmbedValue.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct EmbeddingValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.EmbeddingValue.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.EmbeddingValue.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct ModelValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.ModelValue.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.ModelValue.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct ProductValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.ProductValue.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.ProductValue.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct StructureValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.StructureValue.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.StructureValue.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct CasesValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.CasesValue.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.CasesValue.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct FoldsValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.FoldsValue.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.FoldsValue.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct PrismsValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.PrismsValue.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.PrismsValue.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct Input: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.Input.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.Input.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct Output: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.Output.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.Output.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct Request: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.Request.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.Request.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct Reply: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var `self`: Swift.String
            public var error: WordContracts.API.On.RequestValues.Reply.Error?

            public init(self _self: Swift.String, error: WordContracts.API.On.RequestValues.Reply.Error? = nil) {
                self.`self` = _self
                self.error = error
            }
        }
    }

    extension WordContracts.API.On.RequestValues.SelfValue.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.SelfValue {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.Init.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.Init {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.Default.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.Default {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.TypeValue.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.TypeValue {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.ProtocolValue.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.ProtocolValue {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.SwiftValue.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.SwiftValue {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.InterfaceValue.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.InterfaceValue {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.AnyValue.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.AnyValue {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.String.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.String {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.Error.ErrorValue {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.Error {
        public enum ErrorValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.CallValue.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.CallValue {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.CoproductValue.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.CoproductValue {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.EmbedValue.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.EmbedValue {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.EmbeddingValue.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.EmbeddingValue {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.ModelValue.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.ModelValue {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.ProductValue.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.ProductValue {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.StructureValue.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.StructureValue {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.CasesValue.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.CasesValue {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.FoldsValue.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.FoldsValue {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.PrismsValue.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.PrismsValue {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.Input.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.Input {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.Output.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.Output {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.Request.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.Request {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }

    extension WordContracts.API.On.RequestValues.Reply.Error {
        public init(rawValue: Swift.String) {
            self =
                switch rawValue {
                case "a": .a
                case "b": .b
                default: .other(rawValue)
                }
        }

        public var rawValue: Swift.String { description }

        public var description: Swift.String {
            switch self {
            case .a: "a"
            case .b: "b"
            case .other(let value): value
            }
        }
    }

    extension WordContracts.API.On.RequestValues.Reply {
        public enum Error: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded, RawRepresentable, CustomStringConvertible {
            case a
            case b
            case other(Swift.String)
        }
    }
#endif
