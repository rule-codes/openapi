#if Compiled
    public import Shop_Types

    extension Shop.Path.Order {
        public struct Notes: Sendable {
            let contract: ShopContracts.API
            let orderId: String
        }
    }
#endif
