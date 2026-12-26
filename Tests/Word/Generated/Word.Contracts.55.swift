#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct Product: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var product: Word.Path.Areas.Product { .init(contract: contract) }
    }

    extension Word.Path.Areas.Product {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.ProductValue.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.productValue.get(WordContracts.API.Areas.ProductValue.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
