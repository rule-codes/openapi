#if Compiled
    public import Byte
    public import HTTP
    public import HTTP_Router_Reply
    public import Shop_Types

    extension Shop.Path.Raw {
        public struct Item: Sendable {
            package let contract: ShopContracts.API
            package let fileId: String
        }
    }

    extension Shop.Path.Raw {
        public func callAsFunction(_ fileId: String) -> Shop.Path.Raw.Item { .init(contract: contract, fileId: fileId) }
    }

    extension Shop.Path.Raw.Item {
        public func get() async throws(Shop.Failure) -> [Byte] { try await self.contract.raw.get(fileId: self.fileId).body }

        public func head() async throws(Shop.Failure) { _ = try await self.contract.raw.head(fileId: self.fileId) }

        public func getReply() async throws(Shop.Failure) -> HTTP.Reply.Message<ShopContracts.API.Raw.Reply.GetHeaders, [Byte]> { try await self.contract.raw.get(fileId: self.fileId) }

        public func headReply() async throws(Shop.Failure) -> HTTP.Reply.Message<ShopContracts.API.Raw.Reply.HeadHeaders, HTTP.Reply.Nothing> { try await self.contract.raw.head(fileId: self.fileId) }
    }
#endif
