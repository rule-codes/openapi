#if Compiled
    public import Byte
    public import Shop_Types

    extension Shop.Path.Files.Item {
        public struct Content: Sendable {
            package let contract: ShopContracts.API
            package let fileId: String
        }
    }

    extension Shop.Path.Files.Item {
        public var content: Shop.Path.Files.Item.Content { .init(contract: contract, fileId: fileId) }
    }

    extension Shop.Path.Files.Item.Content {
        public func get() async throws(Shop.Failure) -> [Byte] { try await self.contract.files.content.get(fileId: self.fileId) }
    }
#endif
