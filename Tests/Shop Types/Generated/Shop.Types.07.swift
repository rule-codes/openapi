#if Compiled
    public import Form
    public import Form_Macros

    extension Shop {
        @Form(keys: .snake, arrays: .repeated)
        public struct FilterForm: Hashable, Sendable, Form.Coded {
            public var label: String?
            public var except: Shop.Looped<Shop.FilterForm>?

            public init(label: String? = nil, except: Shop.Looped<Shop.FilterForm>? = nil) {
                self.label = label
                self.except = except
            }
        }
    }
#endif
