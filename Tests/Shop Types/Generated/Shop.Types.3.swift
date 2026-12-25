#if Compiled
    public import Form
    public import Form_Macros

    extension Shop {
        @Form(keys: .snake)
        public struct FilterIndexedForm: Hashable, Sendable, Form.Coded {
            public var label: String?
            public var except: Shop.Looped<Shop.FilterIndexedForm>?

            public init(label: String? = nil, except: Shop.Looped<Shop.FilterIndexedForm>? = nil) {
                self.label = label
                self.except = except
            }
        }
    }
#endif
