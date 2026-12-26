#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct TypeStep: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var type: Word.Path.Areas.TypeStep { .init(contract: contract) }
    }

    extension Word.Path.Areas.TypeStep {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.TypeValue.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.typeValue.get(WordContracts.API.Areas.TypeValue.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
