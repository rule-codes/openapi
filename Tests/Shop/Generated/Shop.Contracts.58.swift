#if Compiled
    public import Shop_Types

    extension Shop.Path {
        public struct Counter: Sendable {
            package let contract: ShopContracts.API
            package let counterId: UInt64
        }
    }

    extension Shop.Path {
        public func counter(_ counterId: UInt64) -> Shop.Path.Counter { .init(contract: contract, counterId: counterId) }
    }

    extension Shop.Path.Counter {
        public func update(
            value: UInt64,
            since: UInt64? = nil,
            small: Int32? = nil,
            many: UInt32? = nil,
            size: UInt? = nil,
            steps: [UInt64]? = nil,
            status: ShopContracts.API.Counters.Request.Update.Status? = nil,
            xShard: UInt32? = nil
        ) async throws(Shop.Failure) -> Shop.Counter {
            try await self.contract.counters.update(
                counterId: self.counterId,
                ShopContracts.API.Counters.Request.UpdateQuery(since: since),
                ShopContracts.API.Counters.Request.UpdateHeaders(xShard: xShard),
                ShopContracts.API.Counters.Request.Update(value: value, small: small, many: many, size: size, steps: steps, status: status)
            )
        }
    }
#endif
