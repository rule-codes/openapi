#if Compiled
    public import HTTP
    public import HTTP_Router_Interface
    public import Shop_Types

    extension Shop.Path {
        public struct Chat: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path {
        public var chat: Shop.Path.Chat { .init(contract: contract) }
    }

    extension Shop.Path.Chat {
        public func create(question: String) async throws(Shop.Failure) -> Shop.Buyer { try await self.contract.chat.create(ShopContracts.API.Chat.Request.Create(question: question)) }

        public func createStream(question: String) async throws(Shop.Failure) -> HTTP.Stream<Shop.Answer, Shop.Failure> {
            try await self.contract.chat.createStream(ShopContracts.API.Chat.Request.Create(question: question))
        }
    }
#endif
