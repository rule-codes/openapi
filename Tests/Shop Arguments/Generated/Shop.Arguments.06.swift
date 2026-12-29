#if Compiled
    import Coder
    import HTTP
    import HTTP_Router_Arguments
    public import JSON
    public import Shop

    extension Shop.API.Labels.Create.Input: JSON.Coded {
        public static var coder: some JSON.Coding<Self> {
            Map.Coder(
                upstream: JSON.Object(
                    JSON.Member("request", HTTP.Body.Multipart.Arguments(Shop.API.Labels.Request.Create.self))
                ),
                forward: { values throws(JSON.Error) in Self(parameters: ((), values)) },
                backward: { (value: borrowing Self) throws(JSON.Error) in value.parameters.1 }
            )
        }
    }
#endif
