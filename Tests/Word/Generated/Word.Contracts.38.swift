#if Compiled
    public import Word_Types

    extension Word.Path {
        public struct On: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path {
        public var on: Word.Path.On { .init(contract: contract) }
    }
#endif
