#if Compiled
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110

    extension Word.Failure {
        public struct Refusal: Swift.Hashable, Swift.Sendable {
            public init() {}
        }
    }

    extension Word.Failure.Refusal: Coding {
        public typealias Input = HTTP::HTTP.Router.Response
        public typealias Output = Word.Failure
        public typealias Buffer = HTTP::HTTP.Router.Response
        public typealias Failure = HTTP::HTTP.Router.Error
        public typealias Body = Swift.Never

        public func parse(_ input: inout HTTP::HTTP.Router.Response) throws(HTTP::HTTP.Router.Error) -> Word.Failure {
            guard input.status.isClientError || input.status.isServerError else { throw .mismatch }
            input.content = nil
            return .refused(input.status)
        }

        public func serialize(_ output: Word.Failure, into buffer: inout HTTP::HTTP.Router.Response) throws(HTTP::HTTP.Router.Error) {
            guard case .refused(let status) = output else { throw .unprintable }
            buffer.status = status
        }
    }
#endif
