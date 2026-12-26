#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct Input: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var input: Word.Path.Areas.Input { .init(contract: contract) }
    }

    extension Word.Path.Areas.Input {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.Input.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.input.get(WordContracts.API.Areas.Input.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
