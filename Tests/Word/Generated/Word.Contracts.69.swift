#if Compiled
    public import Word_Types

    extension Word.Path {
        public struct Filters: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path {
        public var filters: Word.Path.Filters { .init(contract: contract) }
    }

    extension Word.Path.Filters {
        public func create(filter: Word.FilterForm? = nil, init: Swift.String? = nil) async throws(Word.Failure) -> Word.Record {
            try await self.contract.filters.create(WordContracts.API.Filters.Request.Create(filter: filter, init: `init`))
        }
    }
#endif
