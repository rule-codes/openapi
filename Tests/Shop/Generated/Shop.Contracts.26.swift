#if Compiled
    public import Shop_Types

    extension Shop.Path {
        public struct Counters: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path {
        public var counters: Shop.Path.Counters { .init(contract: contract) }
    }
#endif
