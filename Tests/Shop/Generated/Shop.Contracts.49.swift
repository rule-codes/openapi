#if Compiled
    public import Shop_Types

    extension Shop.Path.Gates.Spare {
        public struct Open: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path.Gates.Spare {
        public var open: Shop.Path.Gates.Spare.Open { .init(contract: contract) }
    }

    extension Shop.Path.Gates.Spare.Open {
        @available(*, deprecated, message: "The description marks this call as deprecated.")
        public func create() async throws(Shop.Failure) { try await self.contract.gates.spare.open.create() }
    }
#endif
