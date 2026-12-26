#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct Coproduct: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var coproduct: Word.Path.Areas.Coproduct { .init(contract: contract) }
    }

    extension Word.Path.Areas.Coproduct {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.CoproductValue.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.coproductValue.get(WordContracts.API.Areas.CoproductValue.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
