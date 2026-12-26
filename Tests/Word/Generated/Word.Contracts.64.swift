#if Compiled
    public import Word_Types

    extension Word.Path {
        public struct Run: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path {
        public var run: Word.Path.Run { .init(contract: contract) }
    }
#endif
