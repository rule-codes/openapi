#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct Request: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var request: Word.Path.Areas.Request { .init(contract: contract) }
    }

    extension Word.Path.Areas.Request {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.Request.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.request.get(WordContracts.API.Areas.Request.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
