#if Compiled
    public import Shop_Types

    extension Shop.Path {
        public struct File: Sendable {
            let contract: ShopContracts.API
            let fileId: String
        }
    }

    extension Shop.Path.File {
        public var content: Shop.Path.File.Content { .init(contract: contract, fileId: fileId) }
    }
#endif
