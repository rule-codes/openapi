#if Compiled
    public import Word_Types

    extension Word.Path.Run.Item.Go {
        public struct Steps: Swift.Sendable {
            package let contract: WordContracts.API
            package let id: Swift.String
        }
    }

    extension Word.Path.Run.Item.Go {
        public var steps: Word.Path.Run.Item.Go.Steps { .init(contract: contract, id: id) }
    }

    extension Word.Path.Run.Item.Go.Steps {
        public func get() async throws(Word.Failure) -> Swift.String { try await self.contract.run.go.steps.get(id: self.id) }
    }
#endif
