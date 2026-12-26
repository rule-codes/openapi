#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct SelfStep: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var `self`: Word.Path.Areas.SelfStep { .init(contract: contract) }
    }

    extension Word.Path.Areas.SelfStep {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.SelfValue.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.selfValue.get(WordContracts.API.Areas.SelfValue.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
