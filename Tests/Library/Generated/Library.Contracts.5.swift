#if Compiled
    public import GraphQL_Interface
    import HTTP_Router
    public import Library_Types

    extension Library.Path {
        public struct Query: Sendable {
            package let contract: LibraryContracts.API
        }

        public var query: Library.Path.Query { .init(contract: contract) }
    }

    extension Library.Path.Query {
        public func book<Value>(
            id: String,
            @GraphQL.Builder<Library.Book> _ choose: (GraphQL.Fields<Library.Book>) -> GraphQL.Choice<Library.Book, Value>
        ) async throws(Library.Failure) -> GraphQL.Reply<Value?> {
            try await self.asked(GraphQL.Fields<Library.Catalogue>().book(id: id, choose), named: "book")
        }

        public func books<Value>(
            first: Int32? = nil,
            after: String? = nil,
            filter: Library.BookFilter? = nil,
            order: [Library.Order]? = nil,
            @GraphQL.Builder<Library.BookPage> _ choose: (GraphQL.Fields<Library.BookPage>) -> GraphQL.Choice<Library.BookPage, Value>
        ) async throws(Library.Failure) -> GraphQL.Reply<Value> {
            try await self.asked(GraphQL.Fields<Library.Catalogue>().books(first: first, after: after, filter: filter, order: order, choose), named: "books")
        }

        public func search<Value>(
            text: String,
            @GraphQL.Builder<Library.Found> _ choose: (GraphQL.Fields<Library.Found>) -> GraphQL.Choice<Library.Found, Value>
        ) async throws(Library.Failure) -> GraphQL.Reply<[Value]> {
            try await self.asked(GraphQL.Fields<Library.Catalogue>().search(text: text, choose), named: "search")
        }

        public func node<Value>(
            id: String,
            @GraphQL.Builder<Library.Node> _ choose: (GraphQL.Fields<Library.Node>) -> GraphQL.Choice<Library.Node, Value>
        ) async throws(Library.Failure) -> GraphQL.Reply<Value?> {
            try await self.asked(GraphQL.Fields<Library.Catalogue>().node(id: id, choose), named: "node")
        }

        public func shelves() async throws(Library.Failure) -> GraphQL.Reply<[[String]]?> {
            try await self.asked(GraphQL.Fields<Library.Catalogue>().shelves, named: "shelves")
        }

        public func open() async throws(Library.Failure) -> GraphQL.Reply<Bool> {
            try await self.asked(GraphQL.Fields<Library.Catalogue>().open, named: "open")
        }

        public func genres() async throws(Library.Failure) -> GraphQL.Reply<[Library.Genre]> {
            try await self.asked(GraphQL.Fields<Library.Catalogue>().genres, named: "genres")
        }

        @available(*, deprecated, message: "Use \"books\".")
        public func everything<Value>(
            @GraphQL.Builder<Library.Book> _ choose: (GraphQL.Fields<Library.Book>) -> GraphQL.Choice<Library.Book, Value>
        ) async throws(Library.Failure) -> GraphQL.Reply<[Value?]?> {
            try await self.asked(GraphQL.Fields<Library.Catalogue>().everything(choose), named: "everything")
        }

        private func asked<Value>(_ choice: GraphQL.Choice<Library.Catalogue, Value>, named name: String) async throws(Library.Failure) -> GraphQL.Reply<Value> {
            try await choice.send(.query, named: name, unwritable: .unreadable(.unprintable), unreadable: .unreadable(.malformed)) { (request: GraphQL.Request) async throws(Library.Failure) in
                try await self.contract.graphql.create(LibraryContracts.API.Graphql.Request.Create(query: request.query, operationName: request.operationName, variables: request.variables))
            }
        }
    }
#endif
