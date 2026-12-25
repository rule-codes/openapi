#if Compiled
    public import Shop_Types

    extension Shop.Path {
        public struct Status: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path {
        public var status: Shop.Path.Status { .init(contract: contract) }
    }

    extension Shop.Path.Status {
        public func get() async throws(Shop.Failure) { try await self.contract.status.get() }
    }
#endif
