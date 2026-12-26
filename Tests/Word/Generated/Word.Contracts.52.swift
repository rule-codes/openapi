#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct Embed: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var embed: Word.Path.Areas.Embed { .init(contract: contract) }
    }

    extension Word.Path.Areas.Embed {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.EmbedValue.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.embedValue.get(WordContracts.API.Areas.EmbedValue.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
