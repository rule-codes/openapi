#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct Cases: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var cases: Word.Path.Areas.Cases { .init(contract: contract) }
    }

    extension Word.Path.Areas.Cases {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.CasesValue.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.casesValue.get(WordContracts.API.Areas.CasesValue.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
