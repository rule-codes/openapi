#if Compiled
    public import Coder
    public import IETF_RFC_4648
    public import IETF_RFC_9562
    public import JSON
    import JSON_IETF_RFC_4648
    import JSON_IETF_RFC_9562
    public import JSON_Macros

    extension Word {
        @JSON_Macros::Coded(keys: .snake, nulls: .omitted)
        public struct ProtocolValue: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            public var name: Swift.String
            public var count: Swift.Int64?
            public var token: Coder::Coder.Text<IETF::IETF.RFC.`9562`.UUID>?
            public var data: IETF::IETF.RFC.`4648`.Base64.Bytes?
            public var flag: Swift.Bool?
            public var parent: Word.IndirectValue<Word.ProtocolValue>?
            @JSON_Macros::Rest
            public var additional: [Swift.String: Swift.String]

            public init(
                name: Swift.String,
                count: Swift.Int64? = nil,
                token: Coder::Coder.Text<IETF::IETF.RFC.`9562`.UUID>? = nil,
                data: IETF::IETF.RFC.`4648`.Base64.Bytes? = nil,
                flag: Swift.Bool? = nil,
                parent: Word.IndirectValue<Word.ProtocolValue>? = nil,
                additional: [Swift.String: Swift.String] = [:]
            ) {
                self.name = name
                self.count = count
                self.token = token
                self.data = data
                self.flag = flag
                self.parent = parent
                self.additional = additional
            }
        }
    }
#endif
