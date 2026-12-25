#if Compiled
    public import Shop_Types

    extension Shop.Path {
        public struct Counters: Sendable {
            let contract: ShopContracts.API
        }
    }
#endif
