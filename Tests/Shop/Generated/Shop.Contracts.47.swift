#if Compiled
    public import Shop_Types

    extension Shop.Path {
        public struct Jobs: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path {
        public var jobs: Shop.Path.Jobs { .init(contract: contract) }
    }

    extension Shop.Path.Jobs {
        public func create(text: String, xAccount: String, done: Bool? = nil) async throws(Shop.Failure) -> Shop.Answer {
            try await self.contract.jobs.create(ShopContracts.API.Jobs.Request.CreateHeaders(xAccount: xAccount), ShopContracts.API.Jobs.Request.Create(text: text, done: done))
        }
    }
#endif
