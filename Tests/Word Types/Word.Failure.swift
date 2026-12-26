#if Compiled
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Interface
    public import IETF_RFC_9110

    extension Word {
        public enum Failure: Swift.Error, Swift.Hashable, Swift.Sendable {
            case refused(IETF::IETF.RFC.`9110`.Status)
            case unreachable
            case unreadable
        }
    }

    extension Word.Failure: HTTP::HTTP.Failure {
        public static var refusal: Refusal { Refusal() }

        public static func unreachable(_ error: any Swift.Error) -> Self { .unreachable }

        public static func unreadable(_ error: HTTP::HTTP.Router.Error) -> Self { .unreadable }
    }
#endif
