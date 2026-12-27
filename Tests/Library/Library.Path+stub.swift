#if Compiled
    import Byte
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
                    let body: JSON
                    do throws(JSON.Error) {
                        body = try JSON.parse(String(decoding: (request.content ?? []).map(\.underlying), as: UTF8.self))
                    } catch {
                        throw .unreachable
                    }
                    return .init(
                        status: .ok,
                        headers: [HTTP.Field(name: .contentType, value: .init(unchecked: "application/json"))],
                        content: reply(request.target.reference, body).serialize().utf8.map { Byte($0) }
                    )
                })
            )
        }
    }
#endif
