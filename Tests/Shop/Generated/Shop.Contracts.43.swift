#if Compiled
    public import HTTP
    public import HTTP_Router_Interface
    public import Shop_Types

    extension Shop.Path {
        public struct Selection: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path {
        public var selection: Shop.Path.Selection { .init(contract: contract) }
    }

    extension Shop.Path.Selection {
        public func create() async throws(Shop.Failure) -> HTTP.Stream<Shop.Selection, Shop.Failure> { try await self.contract.selection.create() }
    }
#endif
