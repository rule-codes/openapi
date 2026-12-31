#if Compiled
    public import HTTP
    public import HTTP_Router_Interface
    public import IETF_RFC_3986
    public import Shop_Types

    extension Shop.Path {
        public struct Replay: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path {
        public var replay: Shop.Path.Replay { .init(contract: contract) }
    }

    extension Shop.Path.Replay {
        public func get(url: IETF.RFC.`3986`.URI) async throws(Shop.Failure) -> Shop.Buyer { try await self.contract.replay.get(url: url) }

        public func getStream(url: IETF.RFC.`3986`.URI) async throws(Shop.Failure) -> HTTP.Stream<Shop.Answer, Shop.Failure> { try await self.contract.replay.getStream(url: url) }
    }
#endif
