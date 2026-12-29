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
        public func create(_ headers: ShopContracts.API.Jobs.Request.CreateHeaders, _ request: ShopContracts.API.Jobs.Request.Create) async throws(Shop.Failure) -> Shop.Answer {
            try await self.contract.jobs.create(headers, request)
        }
    }
#endif
