#if Compiled
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110

    extension Shop.Failure {
        public struct Refusal: Hashable, Sendable {
            public init() {}
        }
    }

    extension Shop.Failure.Refusal: Coding {
        public typealias Input = HTTP.Router.Response
        public typealias Output = Shop.Failure
        public typealias Buffer = HTTP.Router.Response
        public typealias Failure = HTTP.Router.Error
        public typealias Body = Never

        public func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Shop.Failure {
            guard input.status.isClientError || input.status.isServerError else { throw .mismatch }
            input.content = nil
            return .refused(input.status)
        }

        public func serialize(_ output: Shop.Failure, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
            guard case .refused(let status) = output else { throw .unprintable }
            buffer.status = status
        }
    }
#endif
