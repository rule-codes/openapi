#if Compiled
    public import Coder
    public import GraphQL_Interface
    public import IETF_RFC_3339
    public import JSON
    import JSON_IETF_RFC_3339

    extension Library {
        public enum Book {}
    }

    extension GraphQL.Fields<Library.Book> {
        public var id: GraphQL.Choice<Library.Book, String> { .init("id") }

        public func title(language: String? = nil) -> GraphQL.Choice<Library.Book, String> {
            .init("title", [.init("language", .named("String"), language)])
        }

        public var genre: GraphQL.Choice<Library.Book, Library.Genre?> { .init("genre") }

        public func author<Value>(@GraphQL.Builder<Library.Person> _ choose: (GraphQL.Fields<Library.Person>) -> GraphQL.Choice<Library.Person, Value>) -> GraphQL.Choice<Library.Book, Value> {
            .init("author", choosing: choose(.init())) { $0 }
        }

        public func coAuthors<Value>(@GraphQL.Builder<Library.Person> _ choose: (GraphQL.Fields<Library.Person>) -> GraphQL.Choice<Library.Person, Value>) -> GraphQL.Choice<Library.Book, [Value?]> {
            .init("coAuthors", choosing: choose(.init())) { $0.optional.list }
        }

        public var price: GraphQL.Choice<Library.Book, Library.Price?> { .init("price") }

        public var rating: GraphQL.Choice<Library.Book, Double?> { .init("rating") }

        public var pages: GraphQL.Choice<Library.Book, Int32> { .init("pages") }

        public var added: GraphQL.Choice<Library.Book, Coder::Coder.Text<IETF.RFC.`3339`.DateTime>> { .init("added") }

        public var extra: GraphQL.Choice<Library.Book, JSON?> { .init("extra") }

        @available(*, deprecated, message: "No longer supported")
        public var isbn: GraphQL.Choice<Library.Book, String?> { .init("isbn") }

        public var `class`: GraphQL.Choice<Library.Book, String?> { .init("class") }

        public func `self`<Value>(@GraphQL.Builder<Library.Book> _ choose: (GraphQL.Fields<Library.Book>) -> GraphQL.Choice<Library.Book, Value>) -> GraphQL.Choice<Library.Book, Value?> {
            .init("self", choosing: choose(.init())) { $0.optional }
        }
    }
#endif
