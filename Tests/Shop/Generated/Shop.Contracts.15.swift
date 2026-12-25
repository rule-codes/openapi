#if Compiled
    public import Shop_Types

    extension Shop.Path.Files {
        public struct Item: Sendable {
            package let contract: ShopContracts.API
            package let fileId: String
        }
    }

    extension Shop.Path.Files {
        public func callAsFunction(_ fileId: String) -> Shop.Path.Files.Item { .init(contract: contract, fileId: fileId) }
    }
#endif
