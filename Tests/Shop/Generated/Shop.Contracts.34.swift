#if Compiled
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Multipart
    public import Shop_Types

    extension Shop.Path {
        public struct Files: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path {
        public var files: Shop.Path.Files { .init(contract: contract) }
    }

    extension Shop.Path.Files {
        public func create(
            file: HTTP.Body.Multipart.File,
            purpose: String,
            meta: Shop.Encoded<ShopContracts.API.Files.Request.Create.Values.Meta>? = nil
        ) async throws(Shop.Failure) -> Shop.Attachment {
            try await self.contract.files.create(ShopContracts.API.Files.Request.Create(file: file, purpose: purpose, meta: meta))
        }
    }
#endif
