#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct SwiftStep: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var swift: Word.Path.Areas.SwiftStep { .init(contract: contract) }
    }

    extension Word.Path.Areas.SwiftStep {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.SwiftValue.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.swiftValue.get(WordContracts.API.Areas.SwiftValue.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
