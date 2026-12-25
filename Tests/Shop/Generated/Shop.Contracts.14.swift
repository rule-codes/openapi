#if Compiled
    public import Coder
    public import IETF_RFC_9562
    public import Shop_Types

    extension Shop.Path {
        public struct Order: Sendable {
            let contract: Shop.API
            let orderId: String
        }
    }

    extension Shop.Path.Order {
        public var notes: Shop.Path.Order.Notes { .init(contract: contract, orderId: orderId) }

        public func note(_ noteId: Coder::Coder.Text<IETF.RFC.`9562`.UUID>) -> Shop.Path.Order.Note { .init(contract: contract, orderId: orderId, noteId: noteId) }

        public func update(note: Shop.Change<Shop.API.Orders.Request.Update.Note>? = nil, created: Shop.API.Orders.Request.Update.Created? = nil) async throws(Shop.Failure) -> Shop.Event {
            try await self.contract.orders.update(orderId: self.orderId, Shop.API.Orders.Request.Update(note: note, created: created))
        }
    }

    extension Shop.Path.Order {
        public struct Notes: Sendable {
            let contract: Shop.API
            let orderId: String
        }
    }

    extension Shop.Path.Order {
        public struct Note: Sendable {
            let contract: Shop.API
            let orderId: String
            let noteId: Coder::Coder.Text<IETF.RFC.`9562`.UUID>
        }
    }

    extension Shop.Path.Order.Note {
        public func get() async throws(Shop.Failure) -> String { try await self.contract.orders.notes.get(orderId: self.orderId, noteId: self.noteId) }
    }
#endif
