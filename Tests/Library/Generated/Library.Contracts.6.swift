#if Compiled
    public import Coder
    public import GraphQL_Interface
    import HTTP_Router
    public import IETF_RFC_3339
    public import JSON
    import JSON_IETF_RFC_3339
    public import Library_Types

    extension Library.Path {
        public struct Mutation: Sendable {
            package let contract: LibraryContracts.API
        }

        public var mutation: Library.Path.Mutation { .init(contract: contract) }
    }

    extension Library.Path.Mutation {
        public func lend<Value>(
            book: String,
            to: Library.PersonInput,
            until: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>? = nil,
            note: JSON? = nil,
            @GraphQL.Builder<Library.Loan> _ choose: (GraphQL.Fields<Library.Loan>) -> GraphQL.Choice<Library.Loan, Value>
        ) async throws(Library.Failure) -> GraphQL.Reply<Value> {
            try await self.asked(GraphQL.Fields<Library.Desk>().lend(book: book, to: to, until: until, note: note, choose), named: "lend")
        }

        public func find<Value>(
            by: Library.PersonKey,
            @GraphQL.Builder<Library.Person> _ choose: (GraphQL.Fields<Library.Person>) -> GraphQL.Choice<Library.Person, Value>
        ) async throws(Library.Failure) -> GraphQL.Reply<Value?> {
            try await self.asked(GraphQL.Fields<Library.Desk>().find(by: by, choose), named: "find")
        }

        private func asked<Value>(_ choice: GraphQL.Choice<Library.Desk, Value>, named name: String) async throws(Library.Failure) -> GraphQL.Reply<Value> {
            try await choice.send(.mutation, named: name, unwritable: .unreadable(.unprintable), unreadable: .unreadable(.malformed)) { (request: GraphQL.Request) async throws(Library.Failure) in
                try await self.contract.graphql.create(LibraryContracts.API.Graphql.Request.Create(query: request.query, operationName: request.operationName, variables: request.variables))
            }
        }
    }
#endif
