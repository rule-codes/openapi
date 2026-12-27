#if Compiled
    public import Coder
    public import Shop_Types

    extension Shop.Path {
        public struct Order: Sendable {
            package let contract: ShopContracts.API
            package let orderId: String
        }
    }

    extension Shop.Path {
        public func order(_ orderId: String) -> Shop.Path.Order { .init(contract: contract, orderId: orderId) }
    }

    extension Shop.Path.Order {
        public func update(
            note: Shop.Change<ShopContracts.API.Orders.Request.Update.Note>? = nil,
            quota: Coder::Coder.Text<UInt64>? = nil,
            filter: Shop.FilterForm? = nil,
            created: ShopContracts.API.Orders.Request.Update.Created? = nil
        ) async throws(Shop.Failure) -> Shop.Event {
            try await self.contract.orders.update(orderId: self.orderId, ShopContracts.API.Orders.Request.Update(note: note, quota: quota, filter: filter, created: created))
        }
    }
#endif
