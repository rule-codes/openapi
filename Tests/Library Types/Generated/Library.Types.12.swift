#if Compiled
    public import Coder
    import Coder_Macros
    public import IETF_RFC_3339
    public import JSON
    import JSON_IETF_RFC_3339
    public import JSON_Macros

    extension Library {
        @Coded(keys: .snake, nulls: .omitted)
        public struct BookFilter: Hashable, Sendable, JSON.Coded {
            public var genre: Library.Genre?
            public var titles: [String?]?
            @Named("addedAfter")
            public var addedAfter: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>?
            @Named("priceBelow")
            public var priceBelow: Library.Price?
            public var any: [Library.BookFilter]?
            public var not: Library.Indirect<Library.BookFilter>?

            public init(
                genre: Library.Genre? = nil,
                titles: [String?]? = nil,
                addedAfter: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>? = nil,
                priceBelow: Library.Price? = nil,
                any: [Library.BookFilter]? = nil,
                not: Library.Indirect<Library.BookFilter>? = nil
            ) {
                self.genre = genre
                self.titles = titles
                self.addedAfter = addedAfter
                self.priceBelow = priceBelow
                self.any = any
                self.not = not
            }
        }
    }
#endif
