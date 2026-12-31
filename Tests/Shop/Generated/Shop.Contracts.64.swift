#if Compiled
    public import Coder
    public import HTTP
    public import HTTP_Router_Interface
    public import IETF_RFC_9562
    public import Shop_Types

    extension Shop.Path.Sample {
        public struct Changes: Sendable {
            package let contract: ShopContracts.API
            package let sampleId: Coder::Coder.Text<IETF.RFC.`9562`.UUID>
        }
    }

    extension Shop.Path.Sample {
        public var changes: Shop.Path.Sample.Changes { .init(contract: contract, sampleId: sampleId) }
    }

    extension Shop.Path.Sample.Changes {
        public func get() async throws(Shop.Failure) -> HTTP.Stream<Shop.Sample, Shop.Failure> { try await self.contract.samples.changes.get(sampleId: self.sampleId) }
    }
#endif
