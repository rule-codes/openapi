#if Compiled
    public import Coder
    public import HTTP
    public import HTTP_Router_Reply
    public import IETF_RFC_9562
    public import Shop_Types

    extension Shop.Path {
        public struct Sample: Sendable {
            package let contract: ShopContracts.API
            package let sampleId: Coder::Coder.Text<IETF.RFC.`9562`.UUID>
        }
    }

    extension Shop.Path {
        public func sample(_ sampleId: Coder::Coder.Text<IETF.RFC.`9562`.UUID>) -> Shop.Path.Sample { .init(contract: contract, sampleId: sampleId) }
    }

    extension Shop.Path.Sample {
        public func update(
            _ query: ShopContracts.API.Samples.Request.UpdateQuery,
            _ headers: ShopContracts.API.Samples.Request.UpdateHeaders,
            _ request: ShopContracts.API.Samples.Request.Update
        ) async throws(Shop.Failure) -> Shop.Sample {
            try await self.contract.samples.update(sampleId: self.sampleId, query, headers, request).body
        }

        public func updateReply(
            _ query: ShopContracts.API.Samples.Request.UpdateQuery,
            _ headers: ShopContracts.API.Samples.Request.UpdateHeaders,
            _ request: ShopContracts.API.Samples.Request.Update
        ) async throws(Shop.Failure) -> HTTP.Reply.Message<ShopContracts.API.Samples.Reply.UpdateHeaders, Shop.Sample> {
            try await self.contract.samples.update(sampleId: self.sampleId, query, headers, request)
        }
    }
#endif
