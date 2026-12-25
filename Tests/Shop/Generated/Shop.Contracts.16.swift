#if Compiled
    public import Byte
    public import Shop_Types

    extension Shop.Path.Files.Item {
        public struct Content: Sendable {
            let contract: ShopContracts.API
            let fileId: String
        }
    }

    extension Shop.Path.Files.Item.Content {
        public func get() async throws(Shop.Failure) -> [Byte] { try await self.contract.files.content.get(fileId: self.fileId) }
    }
#endif
