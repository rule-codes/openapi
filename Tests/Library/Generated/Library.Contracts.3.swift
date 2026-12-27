#if Compiled
    public import Library_Types

    extension Library {
        public struct Path: Sendable {
            package let contract: LibraryContracts.API

            public init(_ api: LibraryContracts.API) { contract = api }
        }
    }
#endif
