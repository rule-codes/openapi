#if Compiled
    public import Shop_Types

    extension Shop.Path {
        public struct Counter: Sendable {
            let contract: ShopContracts.API
            let counterId: UInt64
        }
    }

    extension Shop.Path.Counter {
        public func update(
            _ query: ShopContracts.API.Counters.Request.UpdateQuery,
            _ headers: ShopContracts.API.Counters.Request.UpdateHeaders,
            _ request: ShopContracts.API.Counters.Request.Update
        ) async throws(Shop.Failure) -> Shop.Counter {
            try await self.contract.counters.update(counterId: self.counterId, query, headers, request)
        }
    }
#endif
