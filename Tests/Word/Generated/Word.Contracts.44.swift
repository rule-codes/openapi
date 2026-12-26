#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct ProtocolStep: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var `protocol`: Word.Path.Areas.ProtocolStep { .init(contract: contract) }
    }

    extension Word.Path.Areas.ProtocolStep {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.ProtocolValue.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.protocolValue.get(WordContracts.API.Areas.ProtocolValue.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
