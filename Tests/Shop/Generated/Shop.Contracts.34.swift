#if Compiled
    public import Shop_Types

    extension Shop.Path.Order {
        public struct Notes: Sendable {
            package let contract: ShopContracts.API
            package let orderId: String
        }
    }

    extension Shop.Path.Order {
        public var notes: Shop.Path.Order.Notes { .init(contract: contract, orderId: orderId) }
    }
#endif
