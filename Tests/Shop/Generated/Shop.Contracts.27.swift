#if Compiled
    public import Form
    public import HTTP
    public import HTTP_Router_Reply
    public import Shop_Types

    extension Shop.Path {
        public struct Orders: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path {
        public var orders: Shop.Path.Orders { .init(contract: contract) }
    }

    extension Shop.Path.Orders {
        public func list(
            state: ShopContracts.API.Orders.Request.ListQuery.State? = nil,
            tags: Shop.Joined<String>? = nil,
            filter: Shop.FilterIndexedForm? = nil
        ) async throws(Shop.Failure) -> [Shop.Order] {
            try await self.contract.orders.list(ShopContracts.API.Orders.Request.ListQuery(state: state, tags: tags, filter: filter))
        }

        public func create(
            _ headers: ShopContracts.API.Orders.Request.CreateHeaders,
            _ request: ShopContracts.API.Orders.Request.Create
        ) async throws(Shop.Failure) -> ShopContracts.API.Orders.Reply.CreateReply {
            try await self.contract.orders.create(headers, request).body
        }

        public func query(_ request: String) async throws(Shop.Failure) -> Shop.Order { try await self.contract.orders.query(request) }

        public func createReply(
            _ headers: ShopContracts.API.Orders.Request.CreateHeaders,
            _ request: ShopContracts.API.Orders.Request.Create
        ) async throws(Shop.Failure) -> HTTP.Reply.Message<ShopContracts.API.Orders.Reply.CreateHeaders, ShopContracts.API.Orders.Reply.CreateReply> {
            try await self.contract.orders.create(headers, request)
        }
    }
#endif
