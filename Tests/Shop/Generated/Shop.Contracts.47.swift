#if Compiled
    public import Async_Sequence
    public import HTTP
    public import HTTP_Router_Reply
    public import Shop_Types

    extension Shop.Path {
        public struct Watch: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path {
        public var watch: Shop.Path.Watch { .init(contract: contract) }
    }

    extension Shop.Path.Watch {
        public func get() async throws(Shop.Failure) -> Async.Sequence.Witness<Shop.Tail, Shop.Failure> { try await self.contract.watch.get().body }

        public func getReply() async throws(Shop.Failure) -> HTTP.Reply.Message<ShopContracts.API.Watch.Reply.GetHeaders, Async.Sequence.Witness<Shop.Tail, Shop.Failure>> {
            try await self.contract.watch.get()
        }
    }
#endif
