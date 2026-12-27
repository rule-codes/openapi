#if Compiled
    public import GraphQL_Interface

    extension Library {
        public enum BookPage {}
    }

    extension GraphQL.Fields<Library.BookPage> {
        public func nodes<Value>(@GraphQL.Builder<Library.Book> _ choose: (GraphQL.Fields<Library.Book>) -> GraphQL.Choice<Library.Book, Value>) -> GraphQL.Choice<Library.BookPage, [Value]> {
            .init("nodes", choosing: choose(.init())) { $0.list }
        }

        public var next: GraphQL.Choice<Library.BookPage, String?> { .init("next") }
    }
#endif
