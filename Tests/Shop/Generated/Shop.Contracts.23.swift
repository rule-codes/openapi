#if Compiled
    public import Shop_Types

    extension Shop.Path {
        public struct Raw: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path {
        public var raw: Shop.Path.Raw { .init(contract: contract) }
    }
#endif
