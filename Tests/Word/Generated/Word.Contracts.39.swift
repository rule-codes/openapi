#if Compiled
    public import Word_Types

    extension Word.Path {
        public struct Areas: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path {
        public var areas: Word.Path.Areas { .init(contract: contract) }
    }
#endif
