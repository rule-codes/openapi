#if Compiled
    public import Shop_Types

    extension Shop.Path {
        public struct Samples: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path {
        public var samples: Shop.Path.Samples { .init(contract: contract) }
    }
#endif
