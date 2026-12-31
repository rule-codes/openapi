#if Compiled
    public import HTTP
    public import HTTP_Router_Interface
    public import Shop_Types

    extension Shop.Path.Order {
        public struct Progress: Sendable {
            package let contract: ShopContracts.API
            package let orderId: String
        }
    }

    extension Shop.Path.Order {
        public var progress: Shop.Path.Order.Progress { .init(contract: contract, orderId: orderId) }
    }

    extension Shop.Path.Order.Progress {
        public func get(after: String? = nil) async throws(Shop.Failure) -> Shop.Answer {
            try await self.contract.orders.progress.get(orderId: self.orderId, ShopContracts.API.Orders.Progress.Request.GetQuery(after: after))
        }

        public func getStream(after: String? = nil) async throws(Shop.Failure) -> HTTP.Stream<Shop.Answer, Shop.Failure> {
            try await self.contract.orders.progress.getStream(orderId: self.orderId, ShopContracts.API.Orders.Progress.Request.GetQuery(after: after))
        }
    }
#endif
