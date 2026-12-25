#if Compiled
    public import Shop_Types

    extension Shop {
        public struct Path: Sendable {
            let contract: Shop.API

            public init(_ api: Shop.API) { contract = api }
        }
    }

    extension Shop.Path {
        public var orders: Shop.Path.Orders { .init(contract: contract) }

        public var files: Shop.Path.Files { .init(contract: contract) }

        public func order(_ orderId: String) -> Shop.Path.Order { .init(contract: contract, orderId: orderId) }

        public func file(_ fileId: String) -> Shop.Path.File { .init(contract: contract, fileId: fileId) }
    }
#endif
