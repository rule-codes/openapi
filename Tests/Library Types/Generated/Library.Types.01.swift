#if Compiled
    public import GraphQL_Interface

    extension Library {
        public enum Node {}
    }

    extension GraphQL.Fields<Library.Node> {
        public var id: GraphQL.Choice<Library.Node, String> { .init("id") }

        public func on<Value>(
            _: Library.Book.Type,
            @GraphQL.Builder<Library.Book> _ choose: (GraphQL.Fields<Library.Book>) -> GraphQL.Choice<Library.Book, Value>
        ) -> GraphQL.Choice<Library.Node, Value?> {
            .init(on: "Book", choose(.init()))
        }

        public func on<Value>(
            _: Library.Person.Type,
            @GraphQL.Builder<Library.Person> _ choose: (GraphQL.Fields<Library.Person>) -> GraphQL.Choice<Library.Person, Value>
        ) -> GraphQL.Choice<Library.Node, Value?> {
            .init(on: "Person", choose(.init()))
        }
    }
#endif
