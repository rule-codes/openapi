#if Compiled
    public import GraphQL_Interface

    extension Library {
        public enum Person {}
    }

    extension GraphQL.Fields<Library.Person> {
        public var id: GraphQL.Choice<Library.Person, String> { .init("id") }

        public var name: GraphQL.Choice<Library.Person, String> { .init("name") }

        public func books<Value>(
            first: Int32? = nil,
            @GraphQL.Builder<Library.Book> _ choose: (GraphQL.Fields<Library.Book>) -> GraphQL.Choice<Library.Book, Value>
        ) -> GraphQL.Choice<Library.Person, [Value]> {
            .init("books", [.init("first", .named("Int"), first)], choosing: choose(.init())) { $0.list }
        }
    }
#endif
