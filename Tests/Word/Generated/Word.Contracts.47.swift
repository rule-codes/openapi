#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct `Any`: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var any: Word.Path.Areas.`Any` { .init(contract: contract) }
    }

    extension Word.Path.Areas.`Any` {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.`Any`.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.any.get(WordContracts.API.Areas.`Any`.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
