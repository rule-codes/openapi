#if Compiled
    public import Shop_Types

    extension Shop {
        public struct Path: Sendable {
            let contract: Shop.API

            public init(_ api: Shop.API) { contract = api }
        }
    }

    extension Shop.Path {
        public var counters: Shop.Path.Counters { .init(contract: contract) }

        public var orders: Shop.Path.Orders { .init(contract: contract) }

        public var files: Shop.Path.Files { .init(contract: contract) }

        public var grants: Shop.Path.Grants { .init(contract: contract) }

        public func counter(_ counterId: UInt64) -> Shop.Path.Counter { .init(contract: contract, counterId: counterId) }

        public func order(_ orderId: String) -> Shop.Path.Order { .init(contract: contract, orderId: orderId) }

        public func file(_ fileId: String) -> Shop.Path.File { .init(contract: contract, fileId: fileId) }

        public func assumeRole(role: String, tags: [Shop.API.Request.AssumeRole.Tags]? = nil) async throws(Shop.Failure) -> Shop.API.Reply.AssumeRole {
            try await self.contract.assumeRole(Shop.API.Request.AssumeRole(role: role, tags: tags))
        }
    }
#endif
