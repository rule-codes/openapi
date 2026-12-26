#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct Structure: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var structure: Word.Path.Areas.Structure { .init(contract: contract) }
    }

    extension Word.Path.Areas.Structure {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.StructureValue.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.structureValue.get(WordContracts.API.Areas.StructureValue.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
