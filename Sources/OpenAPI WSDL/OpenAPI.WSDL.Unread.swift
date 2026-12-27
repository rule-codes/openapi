#if WSDL
    public import OpenAPI

    extension OpenAPI.WSDL {

        public struct Unread: Sendable, Hashable {

            public var name: String

            public var reason: Reason

            public init(_ name: String, _ reason: Reason) {
                self.name = name
                self.reason = reason
            }
        }
    }

    extension OpenAPI.WSDL.Unread: CustomStringConvertible {

        public var description: String { "not read: \(name), \(reason)" }
    }
#endif
