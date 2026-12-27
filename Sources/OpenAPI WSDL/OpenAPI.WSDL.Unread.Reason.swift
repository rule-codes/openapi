#if WSDL
    import OpenAPI

    extension OpenAPI.WSDL.Unread {

        public enum Reason: Sendable, Hashable {

            case encoded

            case parts

            case overloaded

            case notification

            case replyHeader(String)

            case abstract

            case mixed
        }
    }

    extension OpenAPI.WSDL.Unread.Reason: CustomStringConvertible {

        public var description: String {
            switch self {
            case .encoded: "since its use is encoded and not literal"
            case .parts: "since its body is not one element"
            case .overloaded: "since another operation has its name"
            case .notification: "since the service sends it unasked"
            case .replyHeader(let name): "the header \(name) of its reply"
            case .abstract: "the types that stand in for it, which a message tells by xsi:type or by another element"
            case .mixed: "the text between its elements"
            }
        }
    }
#endif
