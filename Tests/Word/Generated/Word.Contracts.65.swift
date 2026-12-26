#if Compiled
    public import Word_Types

    extension Word.Path.Run {
        public struct Item: Swift.Sendable {
            package let contract: WordContracts.API
            package let id: Swift.String
        }
    }

    extension Word.Path.Run {
        public func callAsFunction(_ id: Swift.String) -> Word.Path.Run.Item { .init(contract: contract, id: id) }
    }
#endif
