#if Compiled
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110

    extension Library.Failure {
        public struct Refusal: Hashable, Sendable {
            public init() {}
        }
    }

    extension Library.Failure.Refusal: Coding {
        public typealias Input = HTTP.Router.Response
        public typealias Output = Library.Failure
        public typealias Buffer = HTTP.Router.Response
        public typealias Failure = HTTP.Router.Error
        public typealias Body = Never

        public func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Library.Failure {
            guard input.status.isClientError || input.status.isServerError else { throw .mismatch }
            input.content = nil
            return .refused(input.status)
        }

        public func serialize(_ output: Library.Failure, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
            guard case .refused(let status) = output else { throw .unprintable }
            buffer.status = status
        }
    }
#endif
