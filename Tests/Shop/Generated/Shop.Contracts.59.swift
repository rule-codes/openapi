#if Compiled
    public import Coder
    public import IETF_RFC_9562
    public import Shop_Types

    extension Shop.Path {
        public struct Gate: Sendable {
            package let contract: ShopContracts.API
            package let gateId: Coder::Coder.Text<IETF.RFC.`9562`.UUID>
        }
    }

    extension Shop.Path {
        public func gate(_ gateId: Coder::Coder.Text<IETF.RFC.`9562`.UUID>) -> Shop.Path.Gate { .init(contract: contract, gateId: gateId) }
    }

    extension Shop.Path.Gate {
        public func update() async throws(Shop.Failure) { try await self.contract.gates.update(gateId: self.gateId) }

        public func delete() async throws(Shop.Failure) { try await self.contract.gates.delete(gateId: self.gateId) }

        public func open() async throws(Shop.Failure) { try await self.contract.gates.open(gateId: self.gateId) }
    }
#endif
