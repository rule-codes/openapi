#if Compiled
    public import Shop_Types

    extension Shop.Path.Gates {
        public struct All: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path.Gates {
        public var all: Shop.Path.Gates.All { .init(contract: contract) }
    }

    extension Shop.Path.Gates.All {
        public func create() async throws(Shop.Failure) { try await self.contract.gates.all.create() }
    }
#endif
