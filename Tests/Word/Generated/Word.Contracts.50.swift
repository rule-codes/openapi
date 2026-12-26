#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct Call: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var call: Word.Path.Areas.Call { .init(contract: contract) }
    }

    extension Word.Path.Areas.Call {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.CallValue.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.callValue.get(WordContracts.API.Areas.CallValue.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
