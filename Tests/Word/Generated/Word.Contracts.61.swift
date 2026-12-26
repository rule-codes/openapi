#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct Output: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var output: Word.Path.Areas.Output { .init(contract: contract) }
    }

    extension Word.Path.Areas.Output {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.Output.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.output.get(WordContracts.API.Areas.Output.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
