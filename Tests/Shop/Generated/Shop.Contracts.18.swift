#if Compiled
    public import Coder
    public import IETF_RFC_9562
    public import Shop_Types

    extension Shop.Path.Order {
        public struct Note: Sendable {
            let contract: ShopContracts.API
            let orderId: String
            let noteId: Coder::Coder.Text<IETF.RFC.`9562`.UUID>
        }
    }

    extension Shop.Path.Order.Note {
        public func get() async throws(Shop.Failure) -> String { try await self.contract.orders.notes.get(orderId: self.orderId, noteId: self.noteId) }
    }
#endif
