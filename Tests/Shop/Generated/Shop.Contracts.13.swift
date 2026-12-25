#if Compiled
    public import Shop_Types

    extension Shop.Path {
        public struct Counter: Sendable {
            let contract: Shop.API
            let counterId: UInt64
        }
    }

    extension Shop.Path.Counter {
        public func update(
            _ query: Shop.API.Counters.Request.UpdateQuery,
            _ headers: Shop.API.Counters.Request.UpdateHeaders,
            _ request: Shop.API.Counters.Request.Update
        ) async throws(Shop.Failure) -> Shop.Counter {
            try await self.contract.counters.update(counterId: self.counterId, query, headers, request)
        }
    }
#endif
