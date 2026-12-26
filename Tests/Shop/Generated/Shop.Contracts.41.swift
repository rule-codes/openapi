#if Compiled
    public import Shop_Types

    extension Shop.Path {
        public struct Gates: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path {
        public var gates: Shop.Path.Gates { .init(contract: contract) }
    }
#endif
