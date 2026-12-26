#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct String: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var string: Word.Path.Areas.String { .init(contract: contract) }
    }

    extension Word.Path.Areas.String {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.String.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.string.get(WordContracts.API.Areas.String.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
