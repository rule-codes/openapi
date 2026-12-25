#if Compiled
    public import Byte
    public import Shop_Types

    extension Shop.Path {
        public struct File: Sendable {
            let contract: Shop.API
            let fileId: String
        }
    }

    extension Shop.Path.File {
        public var content: Shop.Path.File.Content { .init(contract: contract, fileId: fileId) }
    }

    extension Shop.Path.File {
        public struct Content: Sendable {
            let contract: Shop.API
            let fileId: String
        }
    }

    extension Shop.Path.File.Content {
        public func get() async throws(Shop.Failure) -> [Byte] { try await self.contract.files.content.get(fileId: self.fileId) }
    }
#endif
