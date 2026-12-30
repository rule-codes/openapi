#if Compiled
    public import Shop_Types

    extension Shop.Path {
        public struct Labels: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path {
        public var labels: Shop.Path.Labels { .init(contract: contract) }
    }

    extension Shop.Path.Labels {
        public func create(title: String) async throws(Shop.Failure) { try await self.contract.labels.create(ShopContracts.API.Labels.Request.Create(title: title)) }
    }
#endif
