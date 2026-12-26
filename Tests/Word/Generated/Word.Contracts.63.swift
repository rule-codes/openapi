#if Compiled
    public import Word_Types

    extension Word.Path.Areas {
        public struct Reply: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path.Areas {
        public var reply: Word.Path.Areas.Reply { .init(contract: contract) }
    }

    extension Word.Path.Areas.Reply {
        public func get(self _self: Swift.String? = nil, init: WordContracts.API.Areas.Reply.Request.GetQuery.Init? = nil) async throws(Word.Failure) -> Word.Holder {
            try await self.contract.areas.reply.get(WordContracts.API.Areas.Reply.Request.GetQuery(self: _self, init: `init`))
        }
    }
#endif
