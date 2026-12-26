#if Compiled
    public import Form
    public import Form_Macros

    extension Word {
        @Form_Macros::Form(keys: .snake, arrays: .repeated)
        public struct FilterForm: Swift.Hashable, Swift.Sendable, Form::Form.Coded {
            public var label: Word.ChangeValue<Word.FilterForm.Label>?
            public var `self`: Swift.String?
            public var `init`: Swift.Int64?
            public var string: Word.StringFormForm?
            public var error: Word.ErrorForm?
            public var except: Word.LoopedValue<Word.FilterForm>?
            public var ids: [Swift.Int64]?

            public init(
                label: Word.ChangeValue<Word.FilterForm.Label>? = nil,
                self _self: Swift.String? = nil,
                init: Swift.Int64? = nil,
                string: Word.StringFormForm? = nil,
                error: Word.ErrorForm? = nil,
                except: Word.LoopedValue<Word.FilterForm>? = nil,
                ids: [Swift.Int64]? = nil
            ) {
                self.label = label
                self.`self` = _self
                self.`init` = `init`
                self.string = string
                self.error = error
                self.except = except
                self.ids = ids
            }
        }
    }

    extension Word.FilterForm.Label {
        public var description: Swift.String { rawValue }
    }

    extension Word.FilterForm {
        public enum Label: Swift.String, Swift.Hashable, Swift.Sendable, Form::Form.Coded, CustomStringConvertible {
            case `self`
            case `init`
        }
    }
#endif
