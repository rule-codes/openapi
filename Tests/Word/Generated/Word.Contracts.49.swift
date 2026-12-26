#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct Error: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var error: Word.Path.Areas.Error { .init(contract: contract) }
    }

    extension Word.Path.Areas.Error {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.Error.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.error.get(WordContracts.API.Areas.Error.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
