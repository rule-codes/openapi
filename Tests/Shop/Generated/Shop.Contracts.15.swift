#if Compiled
    public import Shop_Types

    extension Shop.Path.Files {
        public struct Item: Sendable {
            let contract: ShopContracts.API
            let fileId: String
        }
    }

    extension Shop.Path.Files.Item {
        public var content: Shop.Path.Files.Item.Content { .init(contract: contract, fileId: fileId) }
    }
#endif
