#if Compiled
    public import Word_Types

    extension Word.Path {
        public struct Points: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path {
        public var points: Word.Path.Points { .init(contract: contract) }
    }
#endif
