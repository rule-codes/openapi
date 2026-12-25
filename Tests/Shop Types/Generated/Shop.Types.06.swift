#if Compiled
    public import IETF_RFC_4648
    public import JSON
    import JSON_IETF_RFC_4648
    public import JSON_Macros

    extension Shop {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Attachment: Hashable, Sendable, JSON.Coded {
            public var name: String
            public var content: IETF.RFC.`4648`.Base64.Bytes
            public var kept: Bool?

            public init(name: String, content: IETF.RFC.`4648`.Base64.Bytes, kept: Bool? = nil) {
                self.name = name
                self.content = content
                self.kept = kept
            }
        }
    }
#endif
