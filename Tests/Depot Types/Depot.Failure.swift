#if Compiled
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Interface
    public import IETF_RFC_9110
    public import W3C_SOAP

    extension Depot {
        public enum Failure: Swift.Error, Hashable, Sendable {
            case fault(Depot.Fault)
            case refused(IETF.RFC.`9110`.Status)
            case unreachable
            case unreadable
        }
    }

    extension Depot.Failure: HTTP.Failure {
        public static var refusal: Refusal { Refusal() }

        public static func unreachable(_ error: any Swift.Error) -> Self { .unreachable }

        public static func unreadable(_ error: HTTP.Router.Error) -> Self { .unreadable }
    }
#endif
