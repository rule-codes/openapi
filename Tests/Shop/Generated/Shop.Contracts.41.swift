#if Compiled
    public import Async_Sequence
    public import Shop_Types

    extension Shop.Path {
        public struct Tail: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path {
        public var tail: Shop.Path.Tail { .init(contract: contract) }
    }

    extension Shop.Path.Tail {
        public func get() async throws(Shop.Failure) -> Async.Sequence.Witness<Shop.Tail, Shop.Failure> { try await self.contract.tail.get() }
    }
#endif
