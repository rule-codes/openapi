#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct Interface: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var interface: Word.Path.Areas.Interface { .init(contract: contract) }
    }

    extension Word.Path.Areas.Interface {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.InterfaceValue.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.interfaceValue.get(WordContracts.API.Areas.InterfaceValue.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
