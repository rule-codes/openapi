#if Compiled
    public import Shop_Types

    extension Shop.Path {
        public struct Zips: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path {
        public var zips: Shop.Path.Zips { .init(contract: contract) }
    }
#endif
