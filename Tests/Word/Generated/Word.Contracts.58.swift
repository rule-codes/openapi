#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct Folds: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var folds: Word.Path.Areas.Folds { .init(contract: contract) }
    }

    extension Word.Path.Areas.Folds {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.FoldsValue.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.foldsValue.get(WordContracts.API.Areas.FoldsValue.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
