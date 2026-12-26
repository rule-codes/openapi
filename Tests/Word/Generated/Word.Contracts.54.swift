#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct Model: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var model: Word.Path.Areas.Model { .init(contract: contract) }
    }

    extension Word.Path.Areas.Model {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.ModelValue.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.modelValue.get(WordContracts.API.Areas.ModelValue.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
