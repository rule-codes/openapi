#if Compiled
    package import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import IETF_RFC_9110
    public import JSON
    public import Library_Types

    extension Library.Path {

        public static func stub(_ reply: @escaping @Sendable (_ target: String?, _ body: JSON) -> JSON) -> Self {
            Self(
                Library.API(sending: { (request: HTTP.Router.Request) async throws(Library.Failure) in
                    let body = try Self.body(of: request.content)
                    return .init(
                        status: .ok,
                        headers: [HTTP.Field(name: .contentType, value: .init(unchecked: "application/json"))],
                        content: reply(request.target.reference, body).serialize().utf8.map { Byte($0) }
                    )
                })
            )
        }

        package static func body(of content: [Byte]?) throws(Library.Failure) -> JSON {
            do throws(JSON.Error) {
                return try JSON.parse(String(decoding: (content ?? []).map(\.underlying), as: UTF8.self))
            } catch {
                throw .unreachable
            }
        }
    }
#endif
