#if Compiled
    public import Coder
    public import Form
    public import Form_IETF_RFC_4122
    public import HTTP
    public import HTTP_Router_Reply
    public import IETF_RFC_9562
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
            ids: Shop.Joined<Coder::Coder.Text<IETF.RFC.`9562`.UUID>>? = nil
        ) async throws(Shop.Failure) -> [Shop.Order] {
            try await self.contract.orders.list(ShopContracts.API.Orders.Request.ListQuery(state: state, tags: tags, ids: ids))
        }

        public func create(
            _ headers: ShopContracts.API.Orders.Request.CreateHeaders,
            _ request: ShopContracts.API.Orders.Request.Create
        ) async throws(Shop.Failure) -> ShopContracts.API.Orders.Reply.CreateReply {
            try await self.contract.orders.create(headers, request).body
        }

        public func createReply(
            _ headers: ShopContracts.API.Orders.Request.CreateHeaders,
            _ request: ShopContracts.API.Orders.Request.Create
        ) async throws(Shop.Failure) -> HTTP.Reply.Message<ShopContracts.API.Orders.Reply.CreateHeaders, ShopContracts.API.Orders.Reply.CreateReply> {
            try await self.contract.orders.create(headers, request)
        }
    }
#endif
