#if Compiled
    public import Async_Sequence
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Multipart
    public import Shop_Types

    extension Shop.Path.Files {
        public struct Item: Sendable {
            package let contract: ShopContracts.API
            package let fileId: String
        }
    }

    extension Shop.Path.Files {
        public func callAsFunction(_ fileId: String) -> Shop.Path.Files.Item { .init(contract: contract, fileId: fileId) }
    }

    extension Shop.Path.Files.Item {
        public func transcript(file: HTTP.Body.Multipart.File, language: String? = nil) async throws(Shop.Failure) -> String {
            try await self.contract.files.transcript(fileId: self.fileId, ShopContracts.API.Files.Request.Transcript(file: file, language: language))
        }

        public func transcriptStream(file: HTTP.Body.Multipart.File, language: String? = nil) async throws(Shop.Failure) -> Async.Sequence.Witness<Shop.Answer, Shop.Failure> {
            try await self.contract.files.transcriptStream(fileId: self.fileId, ShopContracts.API.Files.Request.Transcript(file: file, language: language))
        }
    }
#endif
