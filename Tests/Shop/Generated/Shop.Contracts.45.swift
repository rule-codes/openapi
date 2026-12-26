#if Compiled
    public import Shop_Types

    extension Shop.Path {
        public struct Receipts: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path {
        public var receipts: Shop.Path.Receipts { .init(contract: contract) }
    }

    extension Shop.Path.Receipts {
        public func create(_ headers: ShopContracts.API.Receipts.Request.CreateHeaders, _ request: ShopContracts.API.Receipts.Request.Create) async throws(Shop.Failure) -> Shop.Answer {
            try await self.contract.receipts.create(headers, request)
        }
    }
#endif
