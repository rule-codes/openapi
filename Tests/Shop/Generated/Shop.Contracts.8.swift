#if Compiled
    public import Shop_Types

    extension Shop.Path {
        public struct Order: Sendable {
            let contract: Shop.API
            let orderId: String
        }
    }

    extension Shop.Path.Order {
        public func update(note: Shop.Change<Shop.API.Orders.Request.Update.Note>? = nil, created: Shop.API.Orders.Request.Update.Created? = nil) async throws(Shop.Failure) -> Shop.Event {
            try await self.contract.orders.update(orderId: self.orderId, Shop.API.Orders.Request.Update(note: note, created: created))
        }
    }
#endif
