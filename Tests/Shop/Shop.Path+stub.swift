#if Compiled
    public import Byte
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import IETF_RFC_9110
    public import Shop_Types

    extension Shop.Path {

        public static func stub(
            at target: String,
            next: String = "",
            as type: String = "application/json",
            _ reply: @escaping @Sendable ([Byte]) -> [Byte] = { $0 }
        ) -> Self {
            Self(
                Shop.API(sending: { (request: HTTP.Router.Request) async throws(Shop.Failure) in
                    guard request.target.reference == target else { throw .unreachable }
                    return .init(
                        status: .ok,
                        headers: [
                            HTTP.Field(name: .contentType, value: .init(unchecked: type)),
                            HTTP.Field(name: .init(unchecked: "X-Next"), value: .init(unchecked: next)),
                        ],
                        content: reply(request.content ?? [])
                    )
                })
            )
        }
    }
#endif
