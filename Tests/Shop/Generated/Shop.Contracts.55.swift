#if Compiled
    public import Byte
    public import Form_JSON
    public import HTTP
    public import HTTP_Router_Reply
    public import JSON
    public import Shop_Types

    extension Shop.Path.Zips {
        public struct Download: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path.Zips {
        public var download: Shop.Path.Zips.Download { .init(contract: contract) }
    }

    extension Shop.Path.Zips.Download {
        public func create(
            shopApiArg: Shop.Zip,
            fields: JSON.Text<[ShopContracts.API.Zips.Download.Request.CreateQuery.FieldsValue]>? = nil,
            shopApiTags: [String]? = nil
        ) async throws(Shop.Failure) -> [Byte] {
            try await self.contract.zips.download.create(
                ShopContracts.API.Zips.Download.Request.CreateQuery(fields: fields),
                ShopContracts.API.Zips.Download.Request.CreateHeaders(shopApiArg: shopApiArg, shopApiTags: shopApiTags)
            ).body
        }

        public func createReply(
            shopApiArg: Shop.Zip,
            fields: JSON.Text<[ShopContracts.API.Zips.Download.Request.CreateQuery.FieldsValue]>? = nil,
            shopApiTags: [String]? = nil
        ) async throws(Shop.Failure) -> HTTP.Reply.Message<ShopContracts.API.Zips.Download.Reply.CreateHeaders, [Byte]> {
            try await self.contract.zips.download.create(
                ShopContracts.API.Zips.Download.Request.CreateQuery(fields: fields),
                ShopContracts.API.Zips.Download.Request.CreateHeaders(shopApiArg: shopApiArg, shopApiTags: shopApiTags)
            )
        }
    }
#endif
