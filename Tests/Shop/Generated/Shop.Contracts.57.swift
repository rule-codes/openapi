#if Compiled
    public import Shop_Types

    extension Shop.Path {
        public struct Members: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path {
        public var members: Shop.Path.Members { .init(contract: contract) }
    }
#endif
