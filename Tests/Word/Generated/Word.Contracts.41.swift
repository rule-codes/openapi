#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct Init: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var `init`: Word.Path.Areas.Init { .init(contract: contract) }
    }

    extension Word.Path.Areas.Init {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.Init.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.`init`.get(WordContracts.API.Areas.Init.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
