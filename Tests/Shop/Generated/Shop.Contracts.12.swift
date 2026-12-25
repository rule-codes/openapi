#if Compiled
    public import Shop_Types

    extension Shop.Path {
        public struct Grants: Sendable {
            let contract: ShopContracts.API
        }
    }

    extension Shop.Path.Grants {
        public func get() async throws(Shop.Failure) -> Shop.Grant { try await self.contract.grants.get() }

        public func replace(_ request: Shop.Grant? = nil) async throws(Shop.Failure) { try await self.contract.grants.replace(request) }
    }
#endif
