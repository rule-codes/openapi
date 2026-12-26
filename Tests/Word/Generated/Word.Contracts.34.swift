#if Compiled
    import Coder_Macros
    public import Form
    public import Form_Macros
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Form
    public import HTTP_Router_Interface
    public import HTTP_Router_JSON
    import IETF_RFC_9110
    public import Interface
    import JSON
    public import Word_Types

    extension WordContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Points: Points.Interface, Swift.Sendable {
            public protocol Interface {
                func get(id: Word.PointIdForm, _ query: WordContracts.API.Points.Request.GetQuery, _ headers: WordContracts.API.Points.Request.GetHeaders) async throws(Word.Failure) -> Word.PointId
            }
        }
    }

    extension WordContracts.API.Points: HTTP::HTTP.Interface {}

    extension WordContracts.API.Points.Get: HTTP::HTTP.Operation {
        @HTTP::HTTP.Route<Input>.Builder
        public static var route: HTTP::HTTP.Route<Input> {
            .get
            "points"
            HTTP::HTTP.Segment.form(Word.PointIdForm.self)
            HTTP::HTTP.Query.form(WordContracts.API.Points.Request.GetQuery.self)
            HTTP::HTTP.Header.record(WordContracts.API.Points.Request.GetHeaders.self)
        }
    }

    extension WordContracts.API.Points {
        public enum Request {}
    }

    extension WordContracts.API.Points.Request {
        @Form_Macros::Form(keys: .snake, arrays: .repeated)
        public struct GetQuery: Swift.Hashable, Swift.Sendable, Form::Form.Coded {
            public var after: Word.PointIdForm?
            public var limit: WordContracts.API.Points.Request.GetQuery.Limit?

            public init(after: Word.PointIdForm? = nil, limit: WordContracts.API.Points.Request.GetQuery.Limit? = nil) {
                self.after = after
                self.limit = limit
            }
        }
    }

    extension WordContracts.API.Points.Request {
        public struct GetHeaders: Swift.Hashable, Swift.Sendable, HTTP::HTTP.Header.Record {
            public var xSelf: Word.PointIdForm?

            public init(xSelf: Word.PointIdForm? = nil) {
                self.xSelf = xSelf
            }
        }
    }

    extension WordContracts.API.Points.Request.GetQuery.Limit.Choice {
        public var description: Swift.String { rawValue }
    }

    extension WordContracts.API.Points.Request.GetQuery.Limit {
        public static var fields: Word.ChoicesValue<Self> {
            .init(
                read: { (node: Form::Form.Node) throws(Form::Form.Error) in
                    if let value = Word.read(Swift.Int64.fields, node) { return .integer(value) }
                    if let value = Word.read(WordContracts.API.Points.Request.GetQuery.Limit.Choice.fields, node) { return .choice(value) }
                    if case .value(let text) = node { return .other(text) }
                    throw .shape(path: [], expected: "one of 2 forms")
                },
                write: { (value: Self, node: inout Form::Form.Node) throws(Form::Form.Error) in
                    switch value {
                    case .integer(let value): try Swift.Int64.fields.serialize(value, into: &node)
                    case .choice(let value): try WordContracts.API.Points.Request.GetQuery.Limit.Choice.fields.serialize(value, into: &node)
                    case .other(let value): node = .value(value)
                    }
                }
            )
        }
    }

    extension WordContracts.API.Points.Request.GetQuery.Limit {
        public enum Choice: Swift.String, Swift.Hashable, Swift.Sendable, Form::Form.Coded, CustomStringConvertible {
            case all
            case none
        }
    }

    extension WordContracts.API.Points.Request.GetQuery {
        public indirect enum Limit: Swift.Hashable, Swift.Sendable, Form::Form.Coded {
            case integer(Swift.Int64)
            case choice(WordContracts.API.Points.Request.GetQuery.Limit.Choice)
            case other(Swift.String)
        }
    }

    extension WordContracts.API.Points.Request.GetHeaders {
        public static var names: [Swift.String] { ["X-Self"] }
        public static var lists: [Swift.String] { [] }
        public static var prefixes: [Swift.String] { [] }

        public init(values: Values, prefixed: [Swift.String: [Swift.String: Swift.String]]) {
            self.init(xSelf: values.xSelf)
        }

        public var values: Values { .init(xSelf: xSelf) }

        public var prefixed: [Swift.String: [Swift.String: Swift.String]] { [:] }
    }

    extension WordContracts.API.Points.Request.GetHeaders {
        @Form_Macros::Form(keys: .snake, arrays: .repeated)
        public struct Values: Swift.Hashable, Swift.Sendable, Form::Form.Coded {
            @Coder_Macros::Named("X-Self")
            public var xSelf: Word.PointIdForm?

            public init(xSelf: Word.PointIdForm? = nil) {
                self.xSelf = xSelf
            }
        }
    }
#endif
