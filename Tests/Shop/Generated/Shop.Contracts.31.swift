#if Compiled
    public import Coder
    public import Form
    public import Form_IETF_RFC_4122
    public import IETF_RFC_9562
    public import Shop_Types

    extension Shop.Path {
        public struct Status: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path {
        public var status: Shop.Path.Status { .init(contract: contract) }
    }

    extension Shop.Path.Status {
        public func get(ids: Shop.Joined<Coder::Coder.Text<IETF.RFC.`9562`.UUID>>? = nil) async throws(Shop.Failure) {
            try await self.contract.status.get(ShopContracts.API.Status.Request.GetQuery(ids: ids))
        }
    }
#endif
