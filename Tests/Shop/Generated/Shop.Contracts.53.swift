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
        public func create(text: String, xAccount: String, done: Bool? = nil) async throws(Shop.Failure) -> Shop.Answer {
            try await self.contract.receipts.create(ShopContracts.API.Receipts.Request.CreateHeaders(xAccount: xAccount), ShopContracts.API.Receipts.Request.Create(text: text, done: done))
        }
    }
#endif
