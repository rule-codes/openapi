#if Compiled
    public import Shop_Types

    extension Shop.Path.Gates {
        public struct Spare: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path.Gates {
        public var spare: Shop.Path.Gates.Spare { .init(contract: contract) }
    }

    extension Shop.Path.Gates.Spare {
        public func delete(keys: [String]? = nil) async throws(Shop.Failure) { try await self.contract.gates.spare.delete(ShopContracts.API.Gates.Spare.Request.DeleteQuery(keys: keys)) }
    }
#endif
