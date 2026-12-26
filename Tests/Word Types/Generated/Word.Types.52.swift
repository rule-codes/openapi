#if Compiled
    public import Coder
    public import Form
    import Form_IETF_RFC_4122
    public import Form_Macros
    public import IETF_RFC_9562

    extension Word {
        @Form_Macros::Form(keys: .snake, arrays: .repeated)
        public struct StringFormForm: Swift.Hashable, Swift.Sendable, Form::Form.Coded {
            public var name: Swift.String
            public var count: Swift.Int64?
            public var token: Coder::Coder.Text<IETF::IETF.RFC.`9562`.UUID>?
            public var flag: Swift.Bool?
            public var parent: Word.LoopedValue<Word.StringFormForm>?
            @Remaining
            public var additional: [Swift.String: Swift.String]

            public init(
                name: Swift.String,
                count: Swift.Int64? = nil,
                token: Coder::Coder.Text<IETF::IETF.RFC.`9562`.UUID>? = nil,
                flag: Swift.Bool? = nil,
                parent: Word.LoopedValue<Word.StringFormForm>? = nil,
                additional: [Swift.String: Swift.String] = [:]
            ) {
                self.name = name
                self.count = count
                self.token = token
                self.flag = flag
                self.parent = parent
                self.additional = additional
            }
        }
    }
#endif
