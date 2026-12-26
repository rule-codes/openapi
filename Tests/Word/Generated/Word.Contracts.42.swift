#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct Default: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var `default`: Word.Path.Areas.Default { .init(contract: contract) }
    }

    extension Word.Path.Areas.Default {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.Default.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.`default`.get(WordContracts.API.Areas.Default.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
