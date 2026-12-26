#if Compiled
    public import Word_Types

    extension Word.Path {
        public struct Flows: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path {
        public var flows: Word.Path.Flows { .init(contract: contract) }
    }
#endif
