#if Compiled
    public import Coder
    import Form_IETF_RFC_4122
    public import HTTP
    import HTTP_Router_Form
    public import HTTP_Router_Interface
    public import HTTP_Router_Reply
    import IETF_RFC_9110
    public import IETF_RFC_9562
    public import Interface
    public import Shop_Types

    extension ShopContracts.API.Orders {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Notes: Notes.Interface, Sendable {
            public protocol Interface {
                func get(orderId: String, noteId: Coder::Coder.Text<IETF.RFC.`9562`.UUID>) async throws(Shop.Failure) -> String
            }
        }
    }

    extension ShopContracts.API.Orders.Notes: HTTP.Interface {}

    extension ShopContracts.API.Orders.Notes.Get: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .get
            "v1/orders"
            \.orderId
            "notes"
            HTTP.Segment.form(Coder::Coder.Text<IETF.RFC.`9562`.UUID>.self)
        }

        public static var reply: HTTP.Reply.Answer<HTTP.Reply.Text, Shop.Failure.Refusal> {
            .init(HTTP.Reply.Text(), or: Shop.Failure.refusal)
        }
    }
#endif
