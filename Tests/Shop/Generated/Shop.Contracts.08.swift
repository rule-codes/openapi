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
            let contract: Shop.API
        }
    }

    extension Shop.Path.Orders {
        public func list(
            state: Shop.API.Orders.Request.ListQuery.State? = nil,
            tags: Shop.Joined<String>? = nil,
            buyers: Shop.Joined<Coder::Coder.Text<IETF.RFC.`9562`.UUID>>? = nil,
            limit: Int64? = nil
        ) async throws(Shop.Failure) -> [Shop.Order] {
            try await self.contract.orders.list(Shop.API.Orders.Request.ListQuery(state: state, tags: tags, buyers: buyers, limit: limit))
        }

        public func create(_ headers: Shop.API.Orders.Request.CreateHeaders, _ request: Shop.API.Orders.Request.Create) async throws(Shop.Failure) -> Shop.API.Orders.Reply.CreateReply {
            try await self.contract.orders.create(headers, request).body
        }

        public func createReply(
            _ headers: Shop.API.Orders.Request.CreateHeaders,
            _ request: Shop.API.Orders.Request.Create
        ) async throws(Shop.Failure) -> HTTP.Reply.Message<Shop.API.Orders.Reply.CreateHeaders, Shop.API.Orders.Reply.CreateReply> {
            try await self.contract.orders.create(headers, request)
        }
    }
#endif
