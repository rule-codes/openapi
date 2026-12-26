#if Compiled
    public import Word_Types

    extension Word {
        public struct Path: Swift.Sendable {
            package let contract: WordContracts.API

            public init(_ api: WordContracts.API) { contract = api }
        }
    }
#endif
