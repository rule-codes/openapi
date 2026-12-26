#if Compiled
    public import Form

    extension Word {
        public indirect enum FlowIdForm: Swift.Hashable, Swift.Sendable, Form::Form.Coded {
            case text(Swift.String)
            case integer(Swift.Int64)
            case other(Swift.String)
        }
    }

    extension Word.FlowIdForm {
        public static var fields: Word.ChoicesValue<Self> {
            .init(
                read: { (node: Form::Form.Node) throws(Form::Form.Error) in
                    if let value = Word.read(Swift.Int64.fields, node) { return .integer(value) }
                    if let value = Word.read(Swift.String.fields, node) { return .text(value) }
                    if case .value(let text) = node { return .other(text) }
                    throw .shape(path: [], expected: "one of 2 forms")
                },
                write: { (value: Self, node: inout Form::Form.Node) throws(Form::Form.Error) in
                    switch value {
                    case .integer(let value): try Swift.Int64.fields.serialize(value, into: &node)
                    case .text(let value): try Swift.String.fields.serialize(value, into: &node)
                    case .other(let value): node = .value(value)
                    }
                }
            )
        }
    }
#endif
