#if Compiled
    public import HTTP
    import HTTP_Router
    public import HTTP_Router_Interface
    public import HTTP_Router_Reply
    public import HTTP_Router_XML
    import IETF_RFC_9110
    public import Interface
    public import Shop_Types
    import XML

    extension ShopContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Grants: Grants.Interface, Sendable {
            public protocol Interface {
                func get() async throws(Shop.Failure) -> Shop.Grant
                func replace(_ request: Shop.Grant?) async throws(Shop.Failure)
            }
        }
    }

    extension ShopContracts.API.Grants: HTTP.Interface {}

    extension ShopContracts.API.Grants.Get: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .get
            "v1/grants"
        }

        public static var reply: HTTP.Reply.Answer<HTTP.Reply.XML<Shop.Grant>, Shop.Failure.Refusal> {
            .init(HTTP.Reply.XML(Shop.Grant.markup, as: XML.Tag("Grant", namespace: "http://shop.example/doc/")), or: Shop.Failure.refusal)
        }
    }

    extension ShopContracts.API.Grants.Replace: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .put
            "v1/grants"
            HTTP.Body.Optional(HTTP.Body.Coded(HTTP.Body.XML(Shop.Grant.markup, as: XML.Tag("Grant", namespace: "http://shop.example/doc/"))))
        }
    }

    extension ShopContracts.API.Grants.Structure {
        public typealias Offered = Interface::Interface.Offer<Interface::Interface.Empty<ShopContracts.API.Grants>, Interface::Interface.Empty<ShopContracts.API.Grants>>
    }
#endif
