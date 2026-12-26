#if Compiled
    public import Byte
    public import HTTP
    public import HTTP_Router_Interface
    public import HTTP_Router_Reply
    import IETF_RFC_9110
    public import Interface
    public import Shop_Types

    extension ShopContracts.API.Files {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Content: Content.Interface, Sendable {
            public protocol Interface {
                func get(fileId: String) async throws(Shop.Failure) -> [Byte]
            }
        }
    }

    extension ShopContracts.API.Files.Content: HTTP.Interface {}

    extension ShopContracts.API.Files.Content.Get: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .get
            "v1/files"
            \.fileId
            "content"
        }

        public static var reply: HTTP.Reply.Answer<HTTP.Reply.Octets, Shop.Failure.Refusal> {
            .init(HTTP.Reply.Octets(), or: Shop.Failure.refusal)
        }
    }

    extension ShopContracts.API.Files.Content.Structure {
        public typealias Offered = Interface::Interface.Offer<Interface::Interface.Empty<ShopContracts.API.Files.Content>, Interface::Interface.Empty<ShopContracts.API.Files.Content>>
    }
#endif
