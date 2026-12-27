#if Compiled
    public import GraphQL_Interface

    extension Library {
        public enum Catalogue {}
    }

    extension GraphQL.Fields<Library.Catalogue> {
        public func book<Value>(
            id: String,
            @GraphQL.Builder<Library.Book> _ choose: (GraphQL.Fields<Library.Book>) -> GraphQL.Choice<Library.Book, Value>
        ) -> GraphQL.Choice<Library.Catalogue, Value?> {
            .init("book", [.init("id", .required(.named("ID")), id)], choosing: choose(.init())) { $0.optional }
        }

        public func books<Value>(
            first: Int32? = nil,
            after: String? = nil,
            filter: Library.BookFilter? = nil,
            order: [Library.Order]? = nil,
            @GraphQL.Builder<Library.BookPage> _ choose: (GraphQL.Fields<Library.BookPage>) -> GraphQL.Choice<Library.BookPage, Value>
        ) -> GraphQL.Choice<Library.Catalogue, Value> {
            .init(
                "books",
                [
                    .init("first", .named("Int"), first),
                    .init("after", .named("String"), after),
                    .init("filter", .named("BookFilter"), filter),
                    .init("order", .list(.required(.named("Order"))), order),
                ],
                choosing: choose(.init())
            ) {
                $0
            }
        }

        public func search<Value>(
            text: String,
            @GraphQL.Builder<Library.Found> _ choose: (GraphQL.Fields<Library.Found>) -> GraphQL.Choice<Library.Found, Value>
        ) -> GraphQL.Choice<Library.Catalogue, [Value]> {
            .init("search", [.init("text", .required(.named("String")), text)], choosing: choose(.init())) { $0.list }
        }

        public func node<Value>(
            id: String,
            @GraphQL.Builder<Library.Node> _ choose: (GraphQL.Fields<Library.Node>) -> GraphQL.Choice<Library.Node, Value>
        ) -> GraphQL.Choice<Library.Catalogue, Value?> {
            .init("node", [.init("id", .required(.named("ID")), id)], choosing: choose(.init())) { $0.optional }
        }

        public var shelves: GraphQL.Choice<Library.Catalogue, [[String]]?> { .init("shelves") }

        public var open: GraphQL.Choice<Library.Catalogue, Bool> { .init("open") }

        public var genres: GraphQL.Choice<Library.Catalogue, [Library.Genre]> { .init("genres") }

        @available(*, deprecated, message: "Use \"books\".")
        public func everything<Value>(@GraphQL.Builder<Library.Book> _ choose: (GraphQL.Fields<Library.Book>) -> GraphQL.Choice<Library.Book, Value>) -> GraphQL.Choice<Library.Catalogue, [Value?]?> {
            .init("everything", choosing: choose(.init())) { $0.optional.list.optional }
        }
    }
#endif
