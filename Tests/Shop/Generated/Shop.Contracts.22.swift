#if Compiled
    public import Coder
    import Form_IETF_RFC_4122
    public import HTTP
    import HTTP_Router
    import HTTP_Router_Form
    public import HTTP_Router_Interface
    import IETF_RFC_9110
    public import IETF_RFC_9562
    public import Interface
    public import Shop_Types

    extension ShopContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Gates: Gates.Interface, Sendable {
            public protocol Interface {
                var all: ShopContracts.API.Gates.All { get }
                var spare: ShopContracts.API.Gates.Spare { get }
                func update(gateId: Coder::Coder.Text<IETF.RFC.`9562`.UUID>) async throws(Shop.Failure)
                func delete(gateId: Coder::Coder.Text<IETF.RFC.`9562`.UUID>) async throws(Shop.Failure)
                func open(gateId: Coder::Coder.Text<IETF.RFC.`9562`.UUID>) async throws(Shop.Failure)
            }
        }
    }

    extension ShopContracts.API.Gates: HTTP.Interface {}

    extension ShopContracts.API.Gates.Update: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            HTTP.Segments.Except("v1/gates/all")
            "v1/gates"
            HTTP.Segment.form(Coder::Coder.Text<IETF.RFC.`9562`.UUID>.self)
        }
    }

    extension ShopContracts.API.Gates.Delete: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .delete
            HTTP.Segments.Except("v1/gates/spare")
            "v1/gates"
            HTTP.Segment.form(Coder::Coder.Text<IETF.RFC.`9562`.UUID>.self)
        }
    }

    extension ShopContracts.API.Gates.Open: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .post
            HTTP.Segments.Except("v1/gates/spare/open")
            "v1/gates"
            HTTP.Segment.form(Coder::Coder.Text<IETF.RFC.`9562`.UUID>.self)
            "open"
        }
    }
#endif
