#if Compiled
    public import JSON
    public import Library_Types

    extension Library.Path {
        public struct Graphql: Sendable {
            package let contract: LibraryContracts.API
        }
    }

    extension Library.Path {
        public var graphql: Library.Path.Graphql { .init(contract: contract) }
    }

    extension Library.Path.Graphql {
        public func create(query: String, operationName: String? = nil, variables: JSON? = nil) async throws(Library.Failure) -> JSON {
            try await self.contract.graphql.create(LibraryContracts.API.Graphql.Request.Create(query: query, operationName: operationName, variables: variables))
        }
    }
#endif
