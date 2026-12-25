#if Compiled
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Multipart
    public import Shop_Types

    extension Shop.Path {
        public struct Files: Sendable {
            let contract: ShopContracts.API
        }
    }

    extension Shop.Path.Files {
        public func callAsFunction(_ fileId: String) -> Shop.Path.Files.Item { .init(contract: contract, fileId: fileId) }

        public func create(file: HTTP.Body.Multipart.File, purpose: String) async throws(Shop.Failure) -> Shop.Attachment {
            try await self.contract.files.create(ShopContracts.API.Files.Request.Create(file: file, purpose: purpose))
        }
    }
#endif
