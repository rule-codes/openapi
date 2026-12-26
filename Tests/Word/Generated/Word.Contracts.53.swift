#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct Embedding: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var embedding: Word.Path.Areas.Embedding { .init(contract: contract) }
    }

    extension Word.Path.Areas.Embedding {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.EmbeddingValue.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.embeddingValue.get(WordContracts.API.Areas.EmbeddingValue.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
