#if Compiled
    public import Shop_Types

    extension Shop {
        public struct Path: Sendable {
            package let contract: ShopContracts.API

            public init(_ api: ShopContracts.API) { contract = api }
        }
    }

    extension Shop.Path {
        public func assumeRole(role: String, tags: [ShopContracts.API.Request.AssumeRole.Tags]? = nil) async throws(Shop.Failure) -> ShopContracts.API.Reply.AssumeRole {
            try await self.contract.assumeRole(ShopContracts.API.Request.AssumeRole(role: role, tags: tags))
        }
    }
#endif
