#if Compiled
    public import Word_Types

    extension Word.Path.Run.Item.Go {
        public struct Input: Swift.Sendable {
            package let contract: WordContracts.API
            package let id: Swift.String
        }
    }

    extension Word.Path.Run.Item.Go {
        public var input: Word.Path.Run.Item.Go.Input { .init(contract: contract, id: id) }
    }

    extension Word.Path.Run.Item.Go.Input {
        public func get() async throws(Word.Failure) -> Swift.String { try await self.contract.run.go.inputValue.get(id: self.id) }
    }
#endif
