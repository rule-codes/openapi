#if Compiled
    public import GraphQL_Interface

    extension Library {
        public enum Bell {}
    }

    extension GraphQL.Fields<Library.Bell> {
        public func returned<Value>(@GraphQL.Builder<Library.Book> _ choose: (GraphQL.Fields<Library.Book>) -> GraphQL.Choice<Library.Book, Value>) -> GraphQL.Choice<Library.Bell, Value?> {
            .init("returned", choosing: choose(.init())) { $0.optional }
        }
    }
#endif
