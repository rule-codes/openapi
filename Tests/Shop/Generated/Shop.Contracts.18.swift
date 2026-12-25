#if Compiled
    public import Shop_Types

    extension Shop.Path {
        public struct Raw: Sendable {
            let contract: ShopContracts.API
        }
    }

    extension Shop.Path.Raw {
        public func callAsFunction(_ fileId: String) -> Shop.Path.Raw.Item { .init(contract: contract, fileId: fileId) }
    }
#endif
