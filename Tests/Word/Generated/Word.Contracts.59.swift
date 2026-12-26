#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct Prisms: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var prisms: Word.Path.Areas.Prisms { .init(contract: contract) }
    }

    extension Word.Path.Areas.Prisms {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.PrismsValue.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.prismsValue.get(WordContracts.API.Areas.PrismsValue.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
