#if Compiled
    public import HTTP
    public import HTTP_Router_Interface
    public import Shop_Types

    extension Shop.Path {
        public struct Alerts: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path {
        public var alerts: Shop.Path.Alerts { .init(contract: contract) }
    }

    extension Shop.Path.Alerts {
        public func get() async throws(Shop.Failure) -> HTTP.Stream<ShopContracts.API.Alerts.Reply.Get, Shop.Failure> { try await self.contract.alerts.get() }
    }
#endif
