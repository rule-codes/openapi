#if Compiled
    import Byte
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import IETF_RFC_9110
    import W3C_SOAP
    import XML

    extension Depot.Failure {
        public struct Refusal: Hashable, Sendable {
            public init() {}
        }
    }

    extension Depot.Failure.Refusal: Coding {
        public typealias Input = HTTP.Router.Response
        public typealias Output = Depot.Failure
        public typealias Buffer = HTTP.Router.Response
        public typealias Failure = HTTP.Router.Error
        public typealias Body = Never

        public func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Depot.Failure {
            guard input.status.isClientError || input.status.isServerError else { throw .mismatch }
            let content = input.content ?? []
            input.content = nil
            do throws(XML.Error) {
                let envelope = try XML.parse(content.map(\.bitPattern)).root
                return try Depot.Fault(envelope: envelope).map(Depot.Failure.fault) ?? .refused(input.status)
            } catch {
                return .refused(input.status)
            }
        }

        public func serialize(_ output: Depot.Failure, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
            switch output {
            case .refused(let status): buffer.status = status

            case .fault(let fault):
                buffer.status = .internalServerError
                do throws(XML.Error) {
                    buffer.content = try fault.envelope(in: .v1_1).serialize.bytes().map(Byte.init(bitPattern:))
                } catch {
                    throw .unprintable
                }

            case .unreachable, .unreadable: throw .unprintable
            }
        }
    }
#endif
