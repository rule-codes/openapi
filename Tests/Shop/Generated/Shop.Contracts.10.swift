#if Compiled
    public import Async_Sequence
    public import Coder
    import Form_IETF_RFC_4122
    public import HTTP
    import HTTP_Router
    import HTTP_Router_Form
    public import HTTP_Router_Interface
    public import HTTP_Router_Reply
    public import HTTP_Router_Stream
    import IETF_RFC_9110
    public import IETF_RFC_9562
    public import Interface
    public import Shop_Types

    extension ShopContracts.API.Samples {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Changes: Changes.Interface, Sendable {
            public protocol Interface {
                func get(sampleId: Coder::Coder.Text<IETF.RFC.`9562`.UUID>) async throws(Shop.Failure) -> Async.Sequence.Witness<Shop.Sample, Shop.Failure>
            }
        }
    }

    extension ShopContracts.API.Samples.Changes: HTTP.Interface {}

    extension ShopContracts.API.Samples.Changes.Get: HTTP.Streaming {
        public typealias Part = Shop.Sample

        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .get
            "v1/samples"
            HTTP.Segment.form(Coder::Coder.Text<IETF.RFC.`9562`.UUID>.self)
            "changes"
            HTTP.Header.Exact<HTTP.Router.Request>(.accept, .init(unchecked: "text/event-stream"))
        }

        public static var stream: HTTP.Reply.Stream { .init(.events) }
    }

    extension ShopContracts.API.Samples.Changes.Structure {
        public typealias Offered = Interface::Interface.Offer<Interface::Interface.Empty<ShopContracts.API.Samples.Changes>, Interface::Interface.Empty<ShopContracts.API.Samples.Changes>>
    }
#endif
