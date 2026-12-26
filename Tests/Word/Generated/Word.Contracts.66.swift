#if Compiled
    public import Word_Types

    extension Word.Path.Run.Item {
        public struct Go: Swift.Sendable {
            package let contract: WordContracts.API
            package let id: Swift.String
        }
    }

    extension Word.Path.Run.Item {
        public var go: Word.Path.Run.Item.Go { .init(contract: contract, id: id) }
    }

    extension Word.Path.Run.Item.Go {
        public func callAsFunction() async throws(Word.Failure) -> Swift.String { try await self.contract.run.go(id: self.id) }
    }
#endif
